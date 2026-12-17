import Foundation
import IOBluetooth
import P30iShared

/// Talks to a paired Soundcore P30i over a classic Bluetooth RFCOMM channel.
///
/// The P30i doesn't advertise a single well-known RFCOMM service, so on each
/// connection attempt we SDP-query the paired device, then try every RFCOMM
/// service it advertises until one answers a RequestState packet correctly.
/// That candidate is then reused until the channel drops.
@MainActor
final class BluetoothManager: NSObject {
    var onStateUpdate: ((A3959StateUpdate) -> Void)?
    var onConnectionChange: ((Bool) -> Void)?

    private var device: IOBluetoothDevice?
    private var channel: IOBluetoothRFCOMMChannel?
    private var receiveBuffer: [UInt8] = []

    private var sdpQueryContinuation: CheckedContinuation<Void, Never>?
    private var channelOpenContinuation: CheckedContinuation<Bool, Never>?
    private var stateResponseContinuation: CheckedContinuation<A3959StateUpdate?, Never>?

    private var loopTask: Task<Void, Never>?

    func start() {
        guard loopTask == nil else { return }
        loopTask = Task { [weak self] in
            await self?.runLoop()
        }
    }

    private func runLoop() async {
        while !Task.isCancelled {
            if channel == nil {
                await connect()
            }
            if channel != nil {
                _ = await requestState()
            }
            try? await Task.sleep(for: .seconds(channel == nil ? 5 : 20))
        }
    }

    func setSoundModes(_ modes: SoundModes) async {
        guard let channel else { return }
        let bytes = SoundcorePacket.encodeOutbound(
            command: SoundcoreCommand.setSoundModes, body: modes.bytes())
        write(bytes, to: channel)
    }

    // MARK: - Connecting

    private static func findPairedDevice() -> IOBluetoothDevice? {
        let devices = IOBluetoothDevice.pairedDevices() as? [IOBluetoothDevice] ?? []
        return devices.first { device in
            (device.name ?? "").localizedCaseInsensitiveContains("P30i")
        }
    }

    private func connect() async {
        guard let device = Self.findPairedDevice() else { return }
        self.device = device

        await withCheckedContinuation { continuation in
            sdpQueryContinuation = continuation
            if device.performSDPQuery(self) != kIOReturnSuccess {
                sdpQueryContinuation = nil
                continuation.resume()
            }
        }

        let records = device.services as? [IOBluetoothSDPServiceRecord] ?? []
        var triedChannelIDs = Set<BluetoothRFCOMMChannelID>()

        for record in records {
            var channelID: BluetoothRFCOMMChannelID = 0
            guard record.getRFCOMMChannelID(&channelID) == kIOReturnSuccess else { continue }
            guard !triedChannelIDs.contains(channelID) else { continue }
            triedChannelIDs.insert(channelID)

            if await tryChannel(channelID, on: device) {
                onConnectionChange?(true)
                return
            }
        }
    }

    private func tryChannel(_ channelID: BluetoothRFCOMMChannelID, on device: IOBluetoothDevice)
        async -> Bool
    {
        var newChannel: IOBluetoothRFCOMMChannel?
        let openedSynchronously =
            device.openRFCOMMChannelAsync(&newChannel, withChannelID: channelID, delegate: self)
            == kIOReturnSuccess
        guard openedSynchronously, let newChannel else { return false }

        let opened = await withCheckedContinuation { continuation in
            channelOpenContinuation = continuation
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(5))
                self?.timeoutChannelOpen()
            }
        }
        guard opened else {
            newChannel.close()
            return false
        }

        channel = newChannel
        receiveBuffer.removeAll()

        guard let response = await requestState() else {
            channel?.close()
            channel = nil
            return false
        }
        onStateUpdate?(response)
        return true
    }

    private func timeoutChannelOpen() {
        channelOpenContinuation?.resume(returning: false)
        channelOpenContinuation = nil
    }

    // MARK: - Requests

    @discardableResult
    private func requestState() async -> A3959StateUpdate? {
        guard let channel else { return nil }
        let bytes = SoundcorePacket.encodeOutbound(command: SoundcoreCommand.requestState, body: [])
        write(bytes, to: channel)

        return await withCheckedContinuation { continuation in
            stateResponseContinuation = continuation
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(3))
                self?.timeoutStateResponse()
            }
        }
    }

    private func timeoutStateResponse() {
        stateResponseContinuation?.resume(returning: nil)
        stateResponseContinuation = nil
    }

    private func write(_ bytes: [UInt8], to channel: IOBluetoothRFCOMMChannel) {
        var mutableBytes = bytes
        _ = mutableBytes.withUnsafeMutableBytes { pointer in
            channel.writeSync(pointer.baseAddress, length: UInt16(bytes.count))
        }
    }

    private func handleDisconnect() {
        channel = nil
        onConnectionChange?(false)
    }
}

extension BluetoothManager: IOBluetoothRFCOMMChannelDelegate {
    nonisolated func rfcommChannelData(
        _ rfcommChannel: IOBluetoothRFCOMMChannel!, data dataPointer: UnsafeMutableRawPointer!,
        length dataLength: Int
    ) {
        let bytes = Array(UnsafeRawBufferPointer(start: dataPointer, count: dataLength))
        Task { @MainActor in self.received(bytes) }
    }

    nonisolated func rfcommChannelOpenComplete(
        _ rfcommChannel: IOBluetoothRFCOMMChannel!, status error: IOReturn
    ) {
        Task { @MainActor in
            self.channelOpenContinuation?.resume(returning: error == kIOReturnSuccess)
            self.channelOpenContinuation = nil
        }
    }

    nonisolated func rfcommChannelClosed(_ rfcommChannel: IOBluetoothRFCOMMChannel!) {
        Task { @MainActor in self.handleDisconnect() }
    }
}

extension BluetoothManager {
    @objc func sdpQueryComplete(_ device: IOBluetoothDevice!, status: IOReturn) {
        sdpQueryContinuation?.resume()
        sdpQueryContinuation = nil
    }

    private func received(_ bytes: [UInt8]) {
        receiveBuffer.append(contentsOf: bytes)
        while let (frame, consumed) = SoundcorePacket.extractInboundFrame(from: receiveBuffer) {
            receiveBuffer.removeFirst(consumed)
            guard (frame.command, frame.subCommand) == SoundcoreCommand.requestState else {
                continue
            }
            guard let update = A3959StateUpdate.parse(body: frame.body) else { continue }
            stateResponseContinuation?.resume(returning: update)
            stateResponseContinuation = nil
            onStateUpdate?(update)
        }
    }
}
