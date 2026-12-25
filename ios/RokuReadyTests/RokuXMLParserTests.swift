import XCTest
@testable import RokuReady

final class RokuXMLParserTests: XCTestCase {
    func testParseDeviceInfoReadsFriendlyNameSerialAndModel() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8" ?>
        <device-info>
            <serial-number>YN00H1234567</serial-number>
            <model-name>Roku Streaming Stick 4K</model-name>
            <friendly-device-name>Living Room Roku</friendly-device-name>
            <user-device-name>Living Room TV</user-device-name>
        </device-info>
        """
        let device = RokuXMLParser.parseDeviceInfo(Data(xml.utf8), ip: "192.168.1.42")
        XCTAssertEqual(device?.ip, "192.168.1.42")
        XCTAssertEqual(device?.serialNumber, "YN00H1234567")
        XCTAssertEqual(device?.modelName, "Roku Streaming Stick 4K")
        XCTAssertEqual(device?.friendlyDeviceName, "Living Room Roku")
        XCTAssertEqual(device?.userDeviceName, "Living Room TV")
        XCTAssertEqual(device?.displayName, "Living Room TV")
    }

    func testParseDeviceInfoFallsBackToFriendlyName() {
        let xml = """
        <device-info>
            <serial-number>ABC</serial-number>
            <friendly-device-name>Bedroom TV</friendly-device-name>
            <user-device-name></user-device-name>
            <model-name>Roku Ultra</model-name>
        </device-info>
        """
        let device = RokuXMLParser.parseDeviceInfo(Data(xml.utf8), ip: "10.0.0.8")
        XCTAssertEqual(device?.displayName, "Bedroom TV")
    }

    func testParseDeviceInfoRejectsNonRokuPayload() {
        let html = Data("<html><body>nope</body></html>".utf8)
        XCTAssertNil(RokuXMLParser.parseDeviceInfo(html, ip: "192.168.1.1"))
    }

    func testParseAppsReadsChannelIDsAndNames() {
        let xml = """
        <?xml version="1.0" encoding="UTF-8" ?>
        <apps>
            <app id="12" type="appl" version="8.1.0">Netflix</app>
            <app id="291097" type="appl" version="4.5.0">Disney Plus</app>
            <app id="837" type="appl" version="2.0">YouTube</app>
        </apps>
        """
        let apps = RokuXMLParser.parseApps(Data(xml.utf8))
        XCTAssertEqual(apps.map(\.id), ["12", "291097", "837"])
        XCTAssertEqual(apps.map(\.name), ["Netflix", "Disney Plus", "YouTube"])
        XCTAssertEqual(apps[1].version, "4.5.0")
    }

    func testParseAppsReturnsEmptyForInvalidXML() {
        XCTAssertTrue(RokuXMLParser.parseApps(Data("not xml".utf8)).isEmpty)
    }
}
