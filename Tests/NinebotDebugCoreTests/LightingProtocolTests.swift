import XCTest
@testable import NinebotDebugCore

final class LightingProtocolTests: XCTestCase {
    func testDefaults() {
        let settings = LightingProtocol.defaults()
        XCTAssertEqual(settings.parking.zone, LightingProtocol.parking)
        XCTAssertEqual(settings.parking.mode, LightingProtocol.breathing)
        XCTAssertEqual(settings.parking.rgb, 0xFFFF69B4)
        XCTAssertEqual(settings.parking.secondRgb, 0xFF00D7FF)
        XCTAssertEqual(settings.parking.strobeHz, 4)
        XCTAssertEqual(settings.running.zone, LightingProtocol.running)
        XCTAssertEqual(settings.running.mode, LightingProtocol.solid)
        XCTAssertEqual(settings.running.rgb, 0xFF87CEFA)
        XCTAssertEqual(settings.running.secondRgb, 0xFFFF4FD8)
    }

    func testSetRequestLayout() {
        let frame = LightingProtocol.setRequest(LightingProtocol.defaults())
        XCTAssertEqual(frame, [
            0x5A, 0xA5, 16, 0x3E, 0x01, 0x70, 0xF1,
            4, 26, 255, 105, 180, 0, 215, 255,
            24, 135, 206, 250, 255, 79, 216, 0xA5
        ])
    }

    func testReadAndResetRequests() {
        XCTAssertEqual(LightingProtocol.readRequest(), [0x5A, 0xA5, 0, 0x3E, 0x01, 0x70, 0xF1])
        XCTAssertEqual(LightingProtocol.resetRequest(),
                       [0x5A, 0xA5, 16, 0x3E, 0x01, 0x70, 0xF1] + [UInt8](repeating: 0, count: 16))
    }

    func testParseReply() throws {
        let reply: [UInt8] = [
            0x5A, 0xA5, 16, 0x01, 0x3E, 0x71, 0xF1,
            4, 73, 10, 20, 30, 1, 2, 3,
            26, 40, 50, 60, 70, 80, 90, 0xA5
        ]
        XCTAssertTrue(LightingProtocol.isReply(reply))
        let settings = try LightingProtocol.readSettings(reply)
        XCTAssertEqual(settings.parking.mode, LightingProtocol.strobe)
        XCTAssertEqual(settings.parking.strobeHz, 10)
        XCTAssertEqual(settings.parking.red, 10)
        XCTAssertEqual(settings.parking.green, 20)
        XCTAssertEqual(settings.parking.blue, 30)
        XCTAssertEqual(settings.parking.secondRgb, 0xFF010203)
        XCTAssertEqual(settings.running.mode, LightingProtocol.breathing)
        XCTAssertEqual(settings.running.strobeHz, 4)
        XCTAssertEqual(settings.running.red, 40)
        XCTAssertEqual(settings.running.secondRgb, 0xFF46505A)
    }

    func testSupportsAlternatingAndRainbow() throws {
        let settings = LightingProtocol.Settings(
            parking: LightingProtocol.State(zone: LightingProtocol.parking, mode: LightingProtocol.alternating,
                                            red: 1, green: 2, blue: 3,
                                            secondRed: 4, secondGreen: 5, secondBlue: 6, strobeHz: 1),
            running: LightingProtocol.State(zone: LightingProtocol.running, mode: LightingProtocol.rainbow,
                                            red: 7, green: 8, blue: 9,
                                            secondRed: 10, secondGreen: 11, secondBlue: 12, strobeHz: 10)
        )
        let request = LightingProtocol.setRequest(settings)
        XCTAssertEqual(request[8], 3)
        XCTAssertEqual(request[15], 76)
        let reply: [UInt8] = [0x5A, 0xA5, 16, 0x01, 0x3E, 0x71, 0xF1] + Array(request[7...])
        XCTAssertEqual(try LightingProtocol.readSettings(reply), settings)
    }

    func testRejectsInvalidReply() {
        let legacy: [UInt8] = [
            0x5A, 0xA5, 10, 0x01, 0x3E, 0x71, 0xF1,
            2, 1, 10, 20, 30, 2, 40, 50, 60, 0xA5
        ]
        var invalidMode: [UInt8] = [
            0x5A, 0xA5, 16, 0x01, 0x3E, 0x71, 0xF1,
            4, 5, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0xA5
        ]
        XCTAssertFalse(LightingProtocol.isReply(legacy))
        XCTAssertFalse(LightingProtocol.isReply(invalidMode))
        invalidMode[8] = 0
        invalidMode[22] = 0
        XCTAssertFalse(LightingProtocol.isReply(invalidMode))
        XCTAssertThrowsError(try LightingProtocol.readSettings(legacy))
    }

    func testReplaceSingleZone() {
        let base = LightingProtocol.defaults()
        let parking = LightingProtocol.State(zone: LightingProtocol.parking,
                                             mode: LightingProtocol.alternating,
                                             red: 1, green: 2, blue: 3,
                                             secondRed: 4, secondGreen: 5, secondBlue: 6,
                                             strobeHz: 7)
        let updated = base.with(parking)
        XCTAssertTrue(updated.parking.sameSetting(parking))
        XCTAssertTrue(updated.running.sameSetting(base.running))
    }

    func testColorConversionAndClamping() {
        let state = LightingProtocol.State(zone: 0, mode: 9, red: 300, green: -5, blue: 128,
                                           secondRed: -1, secondGreen: 256, secondBlue: 127,
                                           strobeHz: 20)
        XCTAssertEqual(state.red, 255)
        XCTAssertEqual(state.green, 0)
        XCTAssertEqual(state.mode, LightingProtocol.rainbow)
        XCTAssertEqual(state.strobeHz, 10)
        XCTAssertEqual(state.rgb & 0xFFFFFF, 0xFF0080)
        XCTAssertEqual(state.secondRgb & 0xFFFFFF, 0x00FF7F)
    }
}
