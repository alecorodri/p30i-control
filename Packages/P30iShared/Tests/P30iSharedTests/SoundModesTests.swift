import XCTest

@testable import P30iShared

final class SoundModesTests: XCTestCase {
    /// Cross-checked against OpenSCQ30's a3959 test suite: setting manual ANC to level 5
    /// while adaptive=5, wind suppression on, and multi-scene stored as Outdoor produces
    /// this exact 7-byte body.
    func testBytesMatchesKnownManualLevelFivePacket() {
        let modes = SoundModes(
            ambientMode: .noiseCanceling,
            automation: .manual,
            manualLevel: 5,
            adaptiveLevel: 5,
            windNoiseSuppression: true,
            windNoiseDetected: false,
            sensitivityLevel: 255,
            multiScene: .outdoor
        )
        XCTAssertEqual(modes.bytes(), [0, 85, 0, 0, 1, 255, 1])
    }

    /// Same fixture, but setting ManualNoiseCanceling to 2 - from OpenSCQ30's
    /// `set_manual_noise_canceling` test.
    func testBytesMatchesKnownManualLevelTwoPacket() {
        let modes = SoundModes(
            ambientMode: .noiseCanceling,
            automation: .manual,
            manualLevel: 2,
            adaptiveLevel: 5,
            windNoiseSuppression: true,
            windNoiseDetected: false,
            sensitivityLevel: 255,
            multiScene: .outdoor
        )
        XCTAssertEqual(modes.bytes(), [0, 37, 0, 0, 1, 255, 1])
    }

    func testParseIsInverseOfBytes() {
        let modes = SoundModes(
            ambientMode: .transparency,
            automation: .multiScene,
            manualLevel: 4,
            adaptiveLevel: 2,
            windNoiseSuppression: false,
            windNoiseDetected: true,
            sensitivityLevel: 7,
            multiScene: .indoor
        )
        XCTAssertEqual(SoundModes.parse(modes.bytes()), modes)
    }

    func testParseRejectsShortInput() {
        XCTAssertNil(SoundModes.parse([0, 85, 0, 0, 1, 255]))
    }
}
