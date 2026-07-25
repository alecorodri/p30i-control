import Combine
import Foundation
import P30iShared

@MainActor
final class DeviceStateStore: ObservableObject {
    @Published private(set) var state: DeviceState = SharedStore.shared.load()

    private let bluetooth: BluetoothManager

    init(bluetooth: BluetoothManager) {
        self.bluetooth = bluetooth
        bluetooth.onStateUpdate = { [weak self] update in
            Task { @MainActor in self?.apply(update) }
        }
        bluetooth.onConnectionChange = { [weak self] connected in
            Task { @MainActor in self?.setConnected(connected) }
        }
        bluetooth.start()
    }

    func setSoundModes(_ modes: SoundModes) {
        state.soundModes = modes
        state.updatedAt = Date()
        SharedStore.shared.save(state)
        Task { await bluetooth.setSoundModes(modes) }
    }

    private func apply(_ update: A3959StateUpdate) {
        state.leftBattery = Int(update.leftBattery)
        state.rightBattery = Int(update.rightBattery)
        state.leftCharging = update.leftCharging
        state.rightCharging = update.rightCharging
        state.soundModes = update.soundModes
        state.isConnected = true
        state.updatedAt = Date()
        SharedStore.shared.save(state)
    }

    private func setConnected(_ connected: Bool) {
        state.isConnected = connected
        SharedStore.shared.save(state)
    }
}
