import XCTest
@testable import RokuReady

final class CompletionStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var store: CompletionStore!
    private let suiteName = "roku-ready-tests-\(UUID().uuidString)"

    override func setUp() {
        super.setUp()
        defaults = UserDefaults(suiteName: suiteName)
        defaults.removePersistentDomain(forName: suiteName)
        store = CompletionStore(defaults: defaults)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        store = nil
        super.tearDown()
    }

    func testRememberInstalledAppsPersistsBySerialWithoutClearingProgress() {
        store.mark(
            serialNumber: "LIVING",
            ip: "192.168.1.20",
            displayName: "Living Room Roku",
            selectedAppIDs: ["netflix"],
            completedAppID: "netflix"
        )

        store.rememberInstalledApps(
            serialNumber: "LIVING",
            ip: "192.168.1.21",
            displayName: "Living Room Roku",
            installedAppIDs: ["netflix", "disneyplus", "youtube"]
        )

        let record = store.record(for: "LIVING")
        XCTAssertEqual(record?.lastIP, "192.168.1.21")
        XCTAssertEqual(record?.installedAppIDs, ["netflix", "disneyplus", "youtube"])
        XCTAssertEqual(record?.selectedAppIDs, ["netflix"])
        XCTAssertEqual(record?.completedAppIDs, ["netflix"])
    }

    func testInstalledAppsAreKeyedBySerialNumber() {
        store.rememberInstalledApps(
            serialNumber: "LIVING",
            ip: "192.168.1.20",
            displayName: "Living Room Roku",
            installedAppIDs: ["netflix"]
        )
        store.rememberInstalledApps(
            serialNumber: "GUEST",
            ip: "192.168.1.30",
            displayName: "Guest Room",
            installedAppIDs: ["hulu", "tubi"]
        )

        XCTAssertEqual(store.record(for: "LIVING")?.installedAppIDs, ["netflix"])
        XCTAssertEqual(store.record(for: "GUEST")?.installedAppIDs, ["hulu", "tubi"])
        XCTAssertNil(store.record(for: "BEDROOM"))
    }

    func testMarkPreservesPreviouslyRememberedInstalledApps() {
        store.rememberInstalledApps(
            serialNumber: "LIVING",
            ip: "192.168.1.20",
            displayName: "Living Room Roku",
            installedAppIDs: ["netflix", "youtube"]
        )
        store.mark(
            serialNumber: "LIVING",
            ip: "192.168.1.20",
            displayName: "Living Room Roku",
            selectedAppIDs: ["netflix"],
            completedAppID: "netflix"
        )

        XCTAssertEqual(store.record(for: "LIVING")?.installedAppIDs, ["netflix", "youtube"])
        XCTAssertEqual(store.record(for: "LIVING")?.completedAppIDs, ["netflix"])
    }

    func testDecodesLegacyRecordsWithoutInstalledAppIDs() throws {
        let legacy = """
        {
          "LIVING": {
            "serialNumber": "LIVING",
            "lastIP": "192.168.1.20",
            "displayName": "Living Room Roku",
            "selectedAppIDs": ["netflix"],
            "completedAppIDs": ["netflix"],
            "skippedAppIDs": [],
            "updatedAt": 0
          }
        }
        """
        defaults.set(Data(legacy.utf8), forKey: "roku-ready-ios-v1")

        let record = store.record(for: "LIVING")
        XCTAssertEqual(record?.displayName, "Living Room Roku")
        XCTAssertEqual(record?.completedAppIDs, ["netflix"])
        XCTAssertEqual(record?.installedAppIDs, [])
    }
}
