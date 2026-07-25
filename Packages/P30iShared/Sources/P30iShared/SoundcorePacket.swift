import Foundation

/// Framing for Soundcore's proprietary binary protocol, spoken over a classic
/// Bluetooth RFCOMM (SPP) channel. Reverse engineered from
/// https://github.com/Oppzippy/OpenSCQ30 (lib/src/devices/soundcore/common/packet).
public enum SoundcorePacket {
    static let outboundHeader: [UInt8] = [0x08, 0xee, 0x00, 0x00, 0x00]
    static let inboundHeader: [UInt8] = [0x09, 0xff, 0x00, 0x00, 0x01]

    public static func checksum(_ bytes: [UInt8]) -> UInt8 {
        bytes.reduce(0) { $0 &+ $1 }
    }

    public static func encodeOutbound(command: (UInt8, UInt8), body: [UInt8]) -> [UInt8] {
        encode(header: outboundHeader, command: command, body: body)
    }

    static func encodeInbound(command: (UInt8, UInt8), body: [UInt8]) -> [UInt8] {
        encode(header: inboundHeader, command: command, body: body)
    }

    private static func encode(header: [UInt8], command: (UInt8, UInt8), body: [UInt8]) -> [UInt8] {
        var bytes = header
        bytes.append(command.0)
        bytes.append(command.1)
        let length = UInt16(header.count + 2 + 2 + body.count + 1)
        bytes.append(UInt8(length & 0xff))
        bytes.append(UInt8(length >> 8))
        bytes.append(contentsOf: body)
        bytes.append(checksum(bytes))
        return bytes
    }

    public struct InboundFrame: Equatable {
        public let command: UInt8
        public let subCommand: UInt8
        public let body: [UInt8]
    }

    /// Attempts to pull one complete, checksum-verified frame off the front of `buffer`.
    /// Returns `nil` when more bytes are needed. Malformed/unrecognized leading bytes
    /// are skipped one at a time so the stream can resynchronize.
    public static func extractInboundFrame(from buffer: [UInt8]) -> (frame: InboundFrame, consumed: Int)? {
        extract(from: buffer, header: inboundHeader)
    }

    static func extractOutboundFrame(from buffer: [UInt8]) -> (frame: InboundFrame, consumed: Int)? {
        extract(from: buffer, header: outboundHeader)
    }

    private static func extract(
        from buffer: [UInt8], header: [UInt8]
    ) -> (frame: InboundFrame, consumed: Int)? {
        let headerAndLengthSize = header.count + 2 + 2
        guard buffer.count >= headerAndLengthSize else { return nil }
        guard Array(buffer[0..<header.count]) == header else { return nil }

        let length = Int(buffer[header.count + 2]) | (Int(buffer[header.count + 3]) << 8)
        guard length >= headerAndLengthSize + 1 else { return nil }
        guard buffer.count >= length else { return nil }

        let frameBytes = Array(buffer[0..<length])
        let expectedChecksum = frameBytes[length - 1]
        guard checksum(Array(frameBytes[0..<(length - 1)])) == expectedChecksum else { return nil }

        let body = Array(frameBytes[headerAndLengthSize..<(length - 1)])
        let frame = InboundFrame(
            command: buffer[header.count], subCommand: buffer[header.count + 1], body: body)
        return (frame, length)
    }
}

public enum SoundcoreCommand {
    public static let requestState: (UInt8, UInt8) = (0x01, 0x01)
    public static let setSoundModes: (UInt8, UInt8) = (0x06, 0x81)
}
