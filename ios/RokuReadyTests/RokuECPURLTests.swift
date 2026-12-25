import XCTest
@testable import RokuReady

final class RokuECPURLTests: XCTestCase {
    func testDeviceInfoAndAppsURLs() {
        XCTAssertEqual(
            RokuECPURL.deviceInfo(ip: "192.168.1.42")?.absoluteString,
            "http://192.168.1.42:8060/query/device-info"
        )
        XCTAssertEqual(
            RokuECPURL.apps(ip: "192.168.1.42")?.absoluteString,
            "http://192.168.1.42:8060/query/apps"
        )
    }

    func testLaunchAndStoreURLs() {
        XCTAssertEqual(
            RokuECPURL.launch(ip: "10.0.0.8", channelID: "291097")?.absoluteString,
            "http://10.0.0.8:8060/launch/291097"
        )
        XCTAssertEqual(
            RokuECPURL.channelStore(ip: "10.0.0.8", contentID: "12")?.absoluteString,
            "http://10.0.0.8:8060/launch/11?contentID=12"
        )
    }

    func testLiteralKeypressEncodesSpecialCharacters() {
        XCTAssertEqual(
            RokuECPURL.literalKeypress(ip: "192.168.0.9", character: "a")?.absoluteString,
            "http://192.168.0.9:8060/keypress/Lit_a"
        )
        XCTAssertEqual(RokuECPURL.encodeLiteral("@"), "%40")
        XCTAssertEqual(
            RokuECPURL.literalKeypress(ip: "192.168.0.9", character: "@")?.absoluteString,
            "http://192.168.0.9:8060/keypress/Lit_%40"
        )
        XCTAssertEqual(
            RokuECPURL.keypress(ip: "192.168.0.9", key: "Backspace")?.absoluteString,
            "http://192.168.0.9:8060/keypress/Backspace"
        )
    }
}
