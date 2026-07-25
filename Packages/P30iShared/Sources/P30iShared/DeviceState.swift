import Foundation

public enum ANCMode: String, Codable, CaseIterable, Sendable {
    case off, transport, outdoor, indoor, adaptive

    public var displayName: String {
        switch self {
        case .off: "Desactivado"
        case .transport: "Transporte"
        case .outdoor: "Exterior"
        case .indoor: "Interior"
        case .adaptive: "Adaptativo"
        }
    }
}

public struct DeviceState: Codable, Sendable, Equatable {
    public var isConnected: Bool
    public var leftBattery: Int
    public var rightBattery: Int
    public var ancMode: ANCMode
    public var updatedAt: Date

    public init(isConnected: Bool, leftBattery: Int, rightBattery: Int, ancMode: ANCMode, updatedAt: Date) {
        self.isConnected = isConnected
        self.leftBattery = leftBattery
        self.rightBattery = rightBattery
        self.ancMode = ancMode
        self.updatedAt = updatedAt
    }

    public static let placeholder = DeviceState(
        isConnected: false,
        leftBattery: 0,
        rightBattery: 0,
        ancMode: .off,
        updatedAt: .distantPast
    )
}
