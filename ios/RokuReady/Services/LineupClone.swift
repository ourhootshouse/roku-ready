import Foundation

struct LineupDiff: Equatable {
    var sourceAppIDs: [String]
    var missingOnTarget: [String]
    var alreadyOnTarget: [String]
}

struct LineupSourceCandidate: Identifiable, Hashable {
    var serialNumber: String
    var displayName: String
    var ip: String
    var appCount: Int?
    var onWiFi: Bool

    var id: String { serialNumber }

    var subtitle: String {
        LineupClone.subtitle(appCount: appCount, onWiFi: onWiFi)
    }
}

enum LineupClone {
    static func catalogAppIDs(in channels: [RokuChannel]) -> [String] {
        let installed = ActivationCatalog.installedIDs(in: channels)
        return ActivationCatalog.apps.map(\.id).filter { installed.contains($0) }
    }

    static func channels(fromCachedAppIDs ids: [String]) -> [RokuChannel] {
        ids.compactMap { id in
            guard let app = ActivationCatalog.byID[id] else { return nil }
            return RokuChannel(id: app.channelID, name: app.name, version: "")
        }
    }

    static func diff(sourceIDs: Set<String>, targetIDs: Set<String>) -> LineupDiff {
        let ordered = ActivationCatalog.apps.map(\.id).filter { sourceIDs.contains($0) }
        return LineupDiff(
            sourceAppIDs: ordered,
            missingOnTarget: ordered.filter { !targetIDs.contains($0) },
            alreadyOnTarget: ordered.filter { targetIDs.contains($0) }
        )
    }

    static func resolvedAppIDs(
        liveChannels: [RokuChannel]?,
        cachedIDs: [String]
    ) -> (ids: [String], usedCache: Bool)? {
        if let liveChannels {
            return (catalogAppIDs(in: liveChannels), false)
        }
        let cached = ActivationCatalog.apps.map(\.id).filter { cachedIDs.contains($0) }
        guard !cached.isEmpty else { return nil }
        return (cached, true)
    }

    static func subtitle(appCount: Int?, onWiFi: Bool) -> String {
        let availability = onWiFi ? "on Wi-Fi" : "saved"
        guard let appCount else { return availability }
        let countText = appCount == 1 ? "1 app" : "\(appCount) apps"
        return "\(countText) · \(availability)"
    }

    static func matchingPillTitle(sourceName: String) -> String {
        "Matching \(sourceName) · Show all"
    }

    static func candidates(
        currentSerial: String,
        discovered: [RokuDevice],
        records: [TVSetupRecord]
    ) -> [LineupSourceCandidate] {
        var bySerial: [String: LineupSourceCandidate] = [:]

        for record in records where record.serialNumber != currentSerial && !record.installedAppIDs.isEmpty {
            bySerial[record.serialNumber] = LineupSourceCandidate(
                serialNumber: record.serialNumber,
                displayName: record.displayName,
                ip: record.lastIP,
                appCount: record.installedAppIDs.count,
                onWiFi: false
            )
        }

        for device in discovered where device.id != currentSerial {
            let serial = device.serialNumber.isEmpty ? device.id : device.serialNumber
            guard serial != currentSerial else { continue }
            let cachedCount = records.first { $0.serialNumber == serial }?.installedAppIDs.count
            bySerial[serial] = LineupSourceCandidate(
                serialNumber: serial,
                displayName: device.displayName,
                ip: device.ip,
                appCount: cachedCount.flatMap { $0 > 0 ? $0 : nil },
                onWiFi: true
            )
        }

        return bySerial.values.sorted {
            $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }
}
