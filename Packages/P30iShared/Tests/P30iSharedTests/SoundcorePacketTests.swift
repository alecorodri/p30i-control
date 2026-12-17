import XCTest

@testable import P30iShared

final class SoundcorePacketTests: XCTestCase {
    func testEncodeOutboundMatchesKnownRequestStatePacket() {
        // Confirmed wire bytes for a RequestState packet, from OpenSCQ30's test suite.
        let expected: [UInt8] = [0x08, 0xee, 0x00, 0x00, 0x00, 0x01, 0x01, 0x0a, 0x00, 0x02]
        let actual = SoundcorePacket.encodeOutbound(command: SoundcoreCommand.requestState, body: [])
        XCTAssertEqual(actual, expected)
    }

    func testChecksumWrapsAt256() {
        XCTAssertEqual(SoundcorePacket.checksum([0xff, 0x02]), 0x01)
        XCTAssertEqual(SoundcorePacket.checksum([1, 2]), 3)
        XCTAssertEqual(SoundcorePacket.checksum([]), 0)
    }

    func testInboundFrameRoundTrips() {
        let bytes = SoundcorePacket.encodeInbound(command: (0x01, 0x01), body: [1, 2, 3])
        guard let (frame, consumed) = SoundcorePacket.extractInboundFrame(from: bytes) else {
            return XCTFail("expected a frame")
        }
        XCTAssertEqual(consumed, bytes.count)
        XCTAssertEqual(frame.command, 0x01)
        XCTAssertEqual(frame.subCommand, 0x01)
        XCTAssertEqual(frame.body, [1, 2, 3])
    }

    func testInboundFrameWaitsForMoreBytesWhenIncomplete() {
        let bytes = SoundcorePacket.encodeInbound(command: (0x01, 0x01), body: [1, 2, 3])
        XCTAssertNil(SoundcorePacket.extractInboundFrame(from: Array(bytes.dropLast(2))))
    }

    func testInboundFrameRejectsBadChecksum() {
        var bytes = SoundcorePacket.encodeInbound(command: (0x01, 0x01), body: [1, 2, 3])
        bytes[bytes.count - 1] ^= 0xff
        XCTAssertNil(SoundcorePacket.extractInboundFrame(from: bytes))
    }
}
