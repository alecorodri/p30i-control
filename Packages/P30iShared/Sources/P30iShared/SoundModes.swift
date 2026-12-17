import Foundation

public enum AmbientMode: UInt8, Codable, CaseIterable, Sendable {
    case noiseCanceling = 0
    case transparency = 1
    case normal = 2

    public var displayName: String {
        switch self {
        case .noiseCanceling: "Cancelación de ruido"
        case .transparency: "Transparencia"
        case .normal: "Normal"
        }
    }
}

public enum NoiseCancelingAutomation: UInt8, Codable, CaseIterable, Sendable {
    case manual = 0
    case adaptive = 1
    case multiScene = 2

    public var displayName: String {
        switch self {
        case .manual: "Manual"
        case .adaptive: "Adaptativo"
        case .multiScene: "Multi-escena"
        }
    }
}

public enum MultiSceneANC: UInt8, Codable, CaseIterable, Sendable {
    case transport = 0
    case outdoor = 1
    case indoor = 2

    public var displayName: String {
        switch self {
        case .transport: "Transporte"
        case .outdoor: "Exterior"
        case .indoor: "Interior"
        }
    }
}

public struct SoundModes: Codable, Sendable, Equatable {
    public var ambientMode: AmbientMode
    public var automation: NoiseCancelingAutomation
    public var manualLevel: UInt8
    public var adaptiveLevel: UInt8
    public var windNoiseSuppression: Bool
    public var windNoiseDetected: Bool
    public var sensitivityLevel: UInt8
    public var multiScene: MultiSceneANC

    public init(
        ambientMode: AmbientMode,
        automation: NoiseCancelingAutomation,
        manualLevel: UInt8,
        adaptiveLevel: UInt8,
        windNoiseSuppression: Bool,
        windNoiseDetected: Bool,
        sensitivityLevel: UInt8,
        multiScene: MultiSceneANC
    ) {
        self.ambientMode = ambientMode
        self.automation = automation
        self.manualLevel = manualLevel
        self.adaptiveLevel = adaptiveLevel
        self.windNoiseSuppression = windNoiseSuppression
        self.windNoiseDetected = windNoiseDetected
        self.sensitivityLevel = sensitivityLevel
        self.multiScene = multiScene
    }

    public static let placeholder = SoundModes(
        ambientMode: .normal,
        automation: .manual,
        manualLevel: 3,
        adaptiveLevel: 3,
        windNoiseSuppression: false,
        windNoiseDetected: false,
        sensitivityLevel: 0,
        multiScene: .transport
    )

    public var summary: String {
        switch ambientMode {
        case .normal: "Sin cancelación"
        case .transparency: "Transparencia"
        case .noiseCanceling:
            switch automation {
            case .manual: "ANC manual \(manualLevel)/5"
            case .adaptive: "ANC adaptativo"
            case .multiScene: "ANC \(multiScene.displayName)"
            }
        }
    }

    /// Wire encoding for the A3959 (Soundcore P30i) SetSoundModes command body,
    /// reverse engineered from https://github.com/Oppzippy/OpenSCQ30 and cross-checked
    /// against two independent real device state dumps.
    public func bytes() -> [UInt8] {
        let manualAdaptive = (manualLevel << 4) | (adaptiveLevel & 0x0F)
        let windByte: UInt8 = (windNoiseSuppression ? 1 : 0) | (windNoiseDetected ? 2 : 0)
        return [
            ambientMode.rawValue,
            manualAdaptive,
            ambientMode.rawValue,
            automation.rawValue,
            windByte,
            sensitivityLevel,
            multiScene.rawValue,
        ]
    }

    public static func parse(_ bytes: some Collection<UInt8>) -> SoundModes? {
        let b = Array(bytes.prefix(7))
        guard b.count == 7,
            let ambientMode = AmbientMode(rawValue: b[0]),
            let automation = NoiseCancelingAutomation(rawValue: b[3]),
            let multiScene = MultiSceneANC(rawValue: b[6])
        else { return nil }
        return SoundModes(
            ambientMode: ambientMode,
            automation: automation,
            manualLevel: (b[1] & 0xF0) >> 4,
            adaptiveLevel: b[1] & 0x0F,
            windNoiseSuppression: (b[4] & 1) != 0,
            windNoiseDetected: (b[4] & 2) != 0,
            sensitivityLevel: b[5],
            multiScene: multiScene
        )
    }
}
