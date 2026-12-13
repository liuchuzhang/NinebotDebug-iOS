import XCTest
@testable import NinebotDebugCore

final class DisplayCapProtocolTests: XCTestCase {
    func testRequestVectors() {
        XCTAssertEqual(DisplayCapProtocol.readRequest(),
                       [0x5A, 0xA5, 0, 0x3E, 0x01, 0x70, 0xF7])
        XCTAssertEqual(DisplayCapProtocol.setRequest(false),
                       [0x5A, 0xA5, 3, 0x3E, 0x01, 0x70, 0xF7, 2, 0, 0xA5])
        XCTAssertEqual(DisplayCapProtocol.setRequest(true),
                       [0x5A, 0xA5, 3, 0x3E, 0x01, 0x70, 0xF7, 2, 1, 0xA5])
    }

    func testReplyVectors() throws {
        let enabled: [UInt8] = [0x5A, 0xA5, 3, 0x01, 0x3E, 0x71, 0xF7, 2, 1, 25]
        let disabled: [UInt8] = [0x5A, 0xA5, 3, 0x01, 0x3E, 0x71, 0xF7, 2, 0, 25]
        XCTAssertTrue(DisplayCapProtocol.isReply(enabled))
        XCTAssertTrue(try DisplayCapProtocol.readEnabled(enabled))
        XCTAssertFalse(try DisplayCapProtocol.readEnabled(disabled))
    }

    func testRejectsLegacyAndMalformedReplies() {
        let legacy: [UInt8] = [0x5A, 0xA5, 3, 0x01, 0x3E, 0x71, 0xF7, 1, 1, 25]
        let invalidState: [UInt8] = [0x5A, 0xA5, 3, 0x01, 0x3E, 0x71, 0xF7, 2, 2, 25]
        XCTAssertFalse(DisplayCapProtocol.isReply(legacy))
        XCTAssertFalse(DisplayCapProtocol.isReply(invalidState))
        XCTAssertFalse(DisplayCapProtocol.isReply(DisplayCapProtocol.setRequest(true)))
        XCTAssertThrowsError(try DisplayCapProtocol.readEnabled(legacy))
    }
}
