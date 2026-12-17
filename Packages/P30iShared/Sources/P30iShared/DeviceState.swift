import Foundation

public struct DeviceState: Codable, Sendable, Equatable {
    public var isConnected: Bool
    public var leftBattery: Int
    public var rightBattery: Int
    public var leftCharging: Bool
    public var rightCharging: Bool
    public var soundModes: SoundModes
    public var updatedAt: Date

    public init(
        isConnected: Bool,
        leftBattery: Int,
        rightBattery: Int,
        leftCharging: Bool,
        rightCharging: Bool,
        soundModes: SoundModes,
        updatedAt: Date
    ) {
        self.isConnected = isConnected
        self.leftBattery = leftBattery
        self.rightBattery = rightBattery
        self.leftCharging = leftCharging
        self.rightCharging = rightCharging
        self.soundModes = soundModes
        self.updatedAt = updatedAt
    }

    public static let placeholder = DeviceState(
        isConnected: false,
        leftBattery: 0,
        rightBattery: 0,
        leftCharging: false,
        rightCharging: false,
        soundModes: .placeholder,
        updatedAt: .distantPast
    )
}
