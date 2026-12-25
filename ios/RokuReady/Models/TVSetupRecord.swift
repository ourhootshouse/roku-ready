import Foundation

struct TVSetupRecord: Codable, Hashable {
    var serialNumber: String
    var lastIP: String
    var displayName: String
    var selectedAppIDs: [String]
    var completedAppIDs: [String]
    var skippedAppIDs: [String]
    var updatedAt: Date

    func isComplete(for appID: String) -> Bool {
        completedAppIDs.contains(appID)
    }
}
