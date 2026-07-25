import XCTest

@testable import P30iShared

final class A3959StateUpdateTests: XCTestCase {
    /// A real A3959 (Soundcore P30i) RequestState response body, taken from
    /// OpenSCQ30's test suite (github.com/Oppzippy/OpenSCQ30, issue #149). The
    /// asserted settings there were: battery 5/10 and 6/10, not charging,
    /// AmbientSoundMode=NoiseCanceling, AdaptiveNoiseCanceling=5/5,
    /// ManualNoiseCanceling=5, MultiSceneNoiseCanceling=Outdoor,
    /// WindNoiseSuppression=true.
    private static let sampleBody: [UInt8] = [
        1, 1, 5, 6, 255, 255, 48, 49, 46, 54, 52, 48, 49, 46, 54, 52, 51, 57, 53,
        57, 68, 69, 68, 54, 54, 57, 50, 68, 66, 54, 70, 52, 254, 254, 101, 120,
        161, 171, 171, 152, 144, 179, 120, 120, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10,
        241, 240, 102, 102, 242, 243, 68, 68, 51, 0, 85, 0, 0, 1, 255, 1, 49, 1, 1,
        0, 1, 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    ]

    func testParseExtractsBatteryAndSoundModes() {
        guard let state = A3959StateUpdate.parse(body: Self.sampleBody) else {
            return XCTFail("expected to parse the sample body")
        }
        XCTAssertEqual(state.leftBattery, 5)
        XCTAssertEqual(state.rightBattery, 6)
        XCTAssertFalse(state.leftCharging)
        XCTAssertFalse(state.rightCharging)
        XCTAssertEqual(state.soundModes.ambientMode, .noiseCanceling)
        XCTAssertEqual(state.soundModes.automation, .manual)
        XCTAssertEqual(state.soundModes.manualLevel, 5)
        XCTAssertEqual(state.soundModes.adaptiveLevel, 5)
        XCTAssertTrue(state.soundModes.windNoiseSuppression)
        XCTAssertFalse(state.soundModes.windNoiseDetected)
        XCTAssertEqual(state.soundModes.multiScene, .outdoor)
    }

    func testParseRejectsTruncatedBody() {
        XCTAssertNil(A3959StateUpdate.parse(body: Array(Self.sampleBody.prefix(64))))
    }
}
