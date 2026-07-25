import Foundation

/// Parses the body of an A3959 (Soundcore P30i) RequestState response.
///
/// Field offsets were derived from https://github.com/Oppzippy/OpenSCQ30's parser
/// (lib/src/devices/soundcore/a3959/packets/inbound/state_update.rs) and confirmed
/// against two independent real device state dumps from that project's test suite:
/// bytes 2-5 are the dual battery block, and bytes 64-70 are the sound modes block
/// in both captures, with values matching their asserted settings exactly.
public struct A3959StateUpdate: Equatable {
    public let leftBattery: UInt8
    public let rightBattery: UInt8
    public let leftCharging: Bool
    public let rightCharging: Bool
    public let soundModes: SoundModes

    private static let soundModesRange = 64..<71

    public static func parse(body: [UInt8]) -> A3959StateUpdate? {
        guard body.count >= soundModesRange.upperBound else { return nil }
        guard let soundModes = SoundModes.parse(body[soundModesRange]) else { return nil }
        return A3959StateUpdate(
            leftBattery: body[2],
            rightBattery: body[3],
            leftCharging: body[4] == 1,
            rightCharging: body[5] == 1,
            soundModes: soundModes
        )
    }
}
