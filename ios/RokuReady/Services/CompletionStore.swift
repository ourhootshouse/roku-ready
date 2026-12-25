import Foundation

final class CompletionStore {
    static let shared = CompletionStore()

    private let defaults: UserDefaults
    private let key = "roku-ready-ios-v1"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    func record(for serialNumber: String) -> TVSetupRecord? {
        load()[serialNumber]
    }

    func allRecords() -> [TVSetupRecord] {
        Array(load().values).sorted { $0.updatedAt > $1.updatedAt }
    }

    func save(_ record: TVSetupRecord) {
        var records = load()
        records[record.serialNumber] = record
        persist(records)
    }

    func rememberInstalledApps(
        serialNumber: String,
        ip: String,
        displayName: String,
        installedAppIDs: [String]
    ) {
        var record = record(for: serialNumber) ?? TVSetupRecord(
            serialNumber: serialNumber,
            lastIP: ip,
            displayName: displayName,
            selectedAppIDs: [],
            completedAppIDs: [],
            skippedAppIDs: [],
            installedAppIDs: installedAppIDs,
            updatedAt: Date()
        )
        record.lastIP = ip
        record.displayName = displayName
        record.installedAppIDs = installedAppIDs
        record.updatedAt = Date()
        save(record)
    }

    func mark(
        serialNumber: String,
        ip: String,
        displayName: String,
        selectedAppIDs: [String],
        completedAppID: String? = nil,
        skippedAppID: String? = nil
    ) {
        var record = record(for: serialNumber) ?? TVSetupRecord(
            serialNumber: serialNumber,
            lastIP: ip,
            displayName: displayName,
            selectedAppIDs: selectedAppIDs,
            completedAppIDs: [],
            skippedAppIDs: [],
            installedAppIDs: [],
            updatedAt: Date()
        )
        record.lastIP = ip
        record.displayName = displayName
        record.selectedAppIDs = selectedAppIDs
        record.updatedAt = Date()

        if let completedAppID {
            if !record.completedAppIDs.contains(completedAppID) {
                record.completedAppIDs.append(completedAppID)
            }
            record.skippedAppIDs.removeAll { $0 == completedAppID }
        }
        if let skippedAppID {
            if !record.skippedAppIDs.contains(skippedAppID) {
                record.skippedAppIDs.append(skippedAppID)
            }
        }
        save(record)
    }

    private func load() -> [String: TVSetupRecord] {
        guard let data = defaults.data(forKey: key) else { return [:] }
        return (try? JSONDecoder().decode([String: TVSetupRecord].self, from: data)) ?? [:]
    }

    private func persist(_ records: [String: TVSetupRecord]) {
        if let data = try? JSONEncoder().encode(records) {
            defaults.set(data, forKey: key)
        }
    }
}
