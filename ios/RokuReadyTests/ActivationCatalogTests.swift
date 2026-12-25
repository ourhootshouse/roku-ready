import XCTest
@testable import RokuReady

final class ActivationCatalogTests: XCTestCase {
    func testMatchesOfficialChannelIDs() {
        let expected: [(String, String)] = [
            ("291097", "disneyplus"),
            ("12", "netflix"),
            ("61322", "max"),
            ("2285", "hulu"),
            ("13", "prime"),
            ("551012", "appletv"),
            ("593099", "peacock"),
            ("31440", "paramount"),
            ("837", "youtube"),
            ("34376", "espn"),
            ("22297", "spotify"),
            ("60212", "youtubekids"),
            ("23333", "pbskids"),
            ("41468", "tubi"),
            ("74519", "pluto"),
        ]

        for (channelID, appID) in expected {
            let channel = RokuChannel(id: channelID, name: "ignored", version: "1")
            XCTAssertEqual(ActivationCatalog.match(channel: channel)?.id, appID, "channel \(channelID)")
        }
    }

    func testFallsBackToNormalizedAppName() {
        XCTAssertEqual(ActivationCatalog.match(appName: "Disney Plus")?.id, "disneyplus")
        XCTAssertEqual(ActivationCatalog.match(appName: "HBO Max")?.id, "max")
        XCTAssertEqual(ActivationCatalog.match(appName: "Prime Video")?.id, "prime")
        XCTAssertEqual(ActivationCatalog.match(appName: "YouTube Kids")?.id, "youtubekids")
        XCTAssertEqual(ActivationCatalog.match(appName: "YouTube Kids App")?.id, "youtubekids")
        XCTAssertEqual(ActivationCatalog.match(appName: "YouTube")?.id, "youtube")
        XCTAssertEqual(ActivationCatalog.match(appName: "PBS KIDS")?.id, "pbskids")
        XCTAssertEqual(
            ActivationCatalog.match(channel: RokuChannel(id: "999999", name: "Pluto TV", version: "1"))?.id,
            "pluto"
        )
    }

    func testActivationURLsAreHTTPS() {
        for app in ActivationCatalog.apps {
            XCTAssertEqual(app.activationURL.scheme, "https", app.name)
        }
        XCTAssertEqual(ActivationCatalog.apps.count, 15)
    }
}
