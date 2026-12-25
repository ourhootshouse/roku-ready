import Foundation

struct TVSetupRecord: Codable, Hashable {
    var serialNumber: String
    var lastIP: String
    var displayName: String
    var selectedAppIDs: [String]
    var completedAppIDs: [String]
    var skippedAppIDs: [String]
    var installedAppIDs: [String]
    var updatedAt: Date

    init(
        serialNumber: String,
        lastIP: String,
        displayName: String,
        selectedAppIDs: [String],
        completedAppIDs: [String],
        skippedAppIDs: [String],
        installedAppIDs: [String] = [],
        updatedAt: Date
    ) {
        self.serialNumber = serialNumber
        self.lastIP = lastIP
        self.displayName = displayName
        self.selectedAppIDs = selectedAppIDs
        self.completedAppIDs = completedAppIDs
        self.skippedAppIDs = skippedAppIDs
        self.installedAppIDs = installedAppIDs
        self.updatedAt = updatedAt
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        serialNumber = try container.decode(String.self, forKey: .serialNumber)
        lastIP = try container.decode(String.self, forKey: .lastIP)
        displayName = try container.decode(String.self, forKey: .displayName)
        selectedAppIDs = try container.decode([String].self, forKey: .selectedAppIDs)
        completedAppIDs = try container.decode([String].self, forKey: .completedAppIDs)
        skippedAppIDs = try container.decode([String].self, forKey: .skippedAppIDs)
        installedAppIDs = try container.decodeIfPresent([String].self, forKey: .installedAppIDs) ?? []
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
    }

    func isComplete(for appID: String) -> Bool {
        completedAppIDs.contains(appID)
    }
}
