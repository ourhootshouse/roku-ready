import XCTest
@testable import RokuReady

final class LineupCloneTests: XCTestCase {
    func testDiffListsMissingAndSharedCatalogAppsInCatalogOrder() {
        let diff = LineupClone.diff(
            sourceIDs: ["youtube", "netflix", "disneyplus", "unknown"],
            targetIDs: ["netflix", "hulu"]
        )

        XCTAssertEqual(diff.sourceAppIDs, ["disneyplus", "netflix", "youtube"])
        XCTAssertEqual(diff.missingOnTarget, ["disneyplus", "youtube"])
        XCTAssertEqual(diff.alreadyOnTarget, ["netflix"])
    }

    func testDiffIsEmptyWhenSourceHasNoCatalogApps() {
        let diff = LineupClone.diff(sourceIDs: ["roku-media-player"], targetIDs: ["netflix"])
        XCTAssertTrue(diff.sourceAppIDs.isEmpty)
        XCTAssertTrue(diff.missingOnTarget.isEmpty)
        XCTAssertTrue(diff.alreadyOnTarget.isEmpty)
    }

    func testResolvedAppIDsPrefersLiveChannelsOverCache() {
        let live = [
            RokuChannel(id: "12", name: "Netflix", version: "1"),
            RokuChannel(id: "837", name: "YouTube", version: "1"),
        ]
        let resolved = LineupClone.resolvedAppIDs(liveChannels: live, cachedIDs: ["disneyplus"])
        XCTAssertEqual(resolved?.ids, ["netflix", "youtube"])
        XCTAssertEqual(resolved?.usedCache, false)
    }

    func testResolvedAppIDsFallsBackToCachedCatalogIDs() {
        let resolved = LineupClone.resolvedAppIDs(
            liveChannels: nil,
            cachedIDs: ["youtube", "not-an-app", "disneyplus"]
        )
        XCTAssertEqual(resolved?.ids, ["disneyplus", "youtube"])
        XCTAssertEqual(resolved?.usedCache, true)
    }

    func testResolvedAppIDsReturnsNilWhenLiveFetchFailsAndCacheIsEmpty() {
        XCTAssertNil(LineupClone.resolvedAppIDs(liveChannels: nil, cachedIDs: []))
        XCTAssertNil(LineupClone.resolvedAppIDs(liveChannels: nil, cachedIDs: ["unknown"]))
    }

    func testCachedAppIDsRebuildCatalogChannels() {
        let channels = LineupClone.channels(fromCachedAppIDs: ["netflix", "missing", "disneyplus"])
        XCTAssertEqual(channels.map(\.id), ["12", "291097"])
        XCTAssertEqual(channels.map(\.name), ["Netflix", "Disney+"])
    }

    func testSubtitleUsesAppCountAndAvailability() {
        XCTAssertEqual(LineupClone.subtitle(appCount: 12, onWiFi: true), "12 apps · on Wi-Fi")
        XCTAssertEqual(LineupClone.subtitle(appCount: 12, onWiFi: false), "12 apps · saved")
        XCTAssertEqual(LineupClone.subtitle(appCount: 1, onWiFi: true), "1 app · on Wi-Fi")
        XCTAssertEqual(LineupClone.subtitle(appCount: nil, onWiFi: true), "on Wi-Fi")
    }

    func testCandidatesIncludeDiscoveredAndRememberedTVsExceptCurrent() {
        let current = RokuDevice(
            ip: "192.168.1.10",
            serialNumber: "CURRENT",
            friendlyDeviceName: "Bedroom",
            userDeviceName: "Bedroom",
            modelName: "Roku"
        )
        let livingRoom = RokuDevice(
            ip: "192.168.1.20",
            serialNumber: "LIVING",
            friendlyDeviceName: "Living Room Roku",
            userDeviceName: "Living Room Roku",
            modelName: "Roku"
        )
        let records = [
            TVSetupRecord(
                serialNumber: "CURRENT",
                lastIP: "192.168.1.10",
                displayName: "Bedroom",
                selectedAppIDs: [],
                completedAppIDs: [],
                skippedAppIDs: [],
                installedAppIDs: ["netflix"],
                updatedAt: Date()
            ),
            TVSetupRecord(
                serialNumber: "LIVING",
                lastIP: "192.168.1.20",
                displayName: "Living Room Roku",
                selectedAppIDs: [],
                completedAppIDs: [],
                skippedAppIDs: [],
                installedAppIDs: ["netflix", "disneyplus"],
                updatedAt: Date()
            ),
            TVSetupRecord(
                serialNumber: "GUEST",
                lastIP: "192.168.1.30",
                displayName: "Guest Room",
                selectedAppIDs: [],
                completedAppIDs: [],
                skippedAppIDs: [],
                installedAppIDs: ["hulu", "youtube", "tubi"],
                updatedAt: Date()
            ),
            TVSetupRecord(
                serialNumber: "EMPTY",
                lastIP: "192.168.1.40",
                displayName: "Old TV",
                selectedAppIDs: ["netflix"],
                completedAppIDs: [],
                skippedAppIDs: [],
                installedAppIDs: [],
                updatedAt: Date()
            ),
        ]

        let candidates = LineupClone.candidates(
            currentSerial: current.serialNumber,
            discovered: [current, livingRoom],
            records: records
        )

        XCTAssertEqual(candidates.map(\.serialNumber), ["GUEST", "LIVING"])
        XCTAssertEqual(candidates[0].subtitle, "3 apps · saved")
        XCTAssertEqual(candidates[1].subtitle, "2 apps · on Wi-Fi")
        XCTAssertTrue(candidates[1].onWiFi)
        XCTAssertFalse(candidates[0].onWiFi)
    }

    func testMatchingPillTitle() {
        XCTAssertEqual(
            LineupClone.matchingPillTitle(sourceName: "Living Room Roku"),
            "Matching Living Room Roku · Show all"
        )
    }
}
