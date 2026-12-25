import Foundation
import Observation

enum SetupRoute: Hashable {
    case lineup
    case relay
}

@Observable
final class SetupSession {
    var path: [SetupRoute] = []
    var devices: [RokuDevice] = []
    var localIP: String?
    var isScanning = false
    var scanProgress = ScanProgress(completed: 0, total: 0)
    var scanMessage = "Looking for Roku TVs on this Wi-Fi…"
    var manualIP = ""
    var errorMessage: String?

    var target: RokuDevice?
    var source: RokuDevice?
    var targetChannels: [RokuChannel] = []
    var sourceChannels: [RokuChannel] = []
    var lineup: [LineupItem] = []
    var isLoadingLineup = false

    var relayIndex = 0
    var safariURL: URL?
    var typeOnTVText = ""
    var isTypingOnTV = false
    var statusMessage: String?

    private let discovery = RokuDiscoveryService()
    private let client = RokuECPClient()
    private let store = CompletionStore.shared

    var selectedItems: [LineupItem] {
        lineup.filter(\.selected)
    }

    var currentRelayItem: LineupItem? {
        let items = selectedItems
        guard items.indices.contains(relayIndex) else { return nil }
        return items[relayIndex]
    }

    func record(for device: RokuDevice) -> TVSetupRecord? {
        store.record(for: device.serialNumber)
    }

    @MainActor
    func scan() async {
        isScanning = true
        errorMessage = nil
        scanMessage = "Looking for Roku TVs on this Wi-Fi…"
        scanProgress = ScanProgress(completed: 0, total: 254)

        let result = await discovery.scanLocalSubnet { [weak self] progress in
            Task { @MainActor in
                self?.scanProgress = progress
            }
        }

        localIP = result.localIP
        devices = merge(discovered: result.devices, existing: devices)
        isScanning = false

        if result.localIP == nil {
            scanMessage = "Connect this iPhone to Wi-Fi, then scan again."
        } else if devices.isEmpty {
            scanMessage = "No Rokus found. Stay on the same Wi-Fi as the TV, or enter its IP."
        } else {
            scanMessage = devices.count == 1 ? "Found 1 Roku." : "Found \(devices.count) Rokus."
        }
    }

    @MainActor
    func addManualIP() async {
        let ip = manualIP.trimmingCharacters(in: .whitespacesAndNewlines)
        guard Subnet.isValidIPv4(ip) else {
            errorMessage = "Enter a TV IP like 192.168.1.42"
            return
        }
        errorMessage = nil
        scanMessage = "Checking \(ip)…"
        if let device = await discovery.probe(ip: ip) {
            devices = merge(discovered: [device], existing: devices)
            scanMessage = "Found \(device.displayName)."
        } else {
            errorMessage = "No Roku answered at \(ip). Check the IP and Wi-Fi."
        }
    }

    @MainActor
    func chooseTarget(_ device: RokuDevice) async {
        target = device
        if source?.id == device.id {
            source = nil
        }
        path = [.lineup]
        await loadLineup()
    }

    @MainActor
    func chooseSource(_ device: RokuDevice?) async {
        source = device
        await loadLineup()
    }

    @MainActor
    func loadLineup() async {
        guard let target else { return }
        isLoadingLineup = true
        errorMessage = nil
        defer { isLoadingLineup = false }

        do {
            targetChannels = try await client.fetchApps(ip: target.ip)
        } catch {
            targetChannels = []
            errorMessage = "Could not read apps from \(target.displayName)."
        }

        if let source {
            sourceChannels = (try? await client.fetchApps(ip: source.ip)) ?? []
        } else {
            sourceChannels = []
        }

        rebuildLineup()
    }

    func rebuildLineup() {
        let targetIDs = ActivationCatalog.installedIDs(in: targetChannels)
        let sourceIDs = ActivationCatalog.installedIDs(in: sourceChannels)
        let saved = target.flatMap { store.record(for: $0.serialNumber) }
        let previouslySelected = Set(saved?.selectedAppIDs ?? [])
        let completed = Set(saved?.completedAppIDs ?? [])

        lineup = ActivationCatalog.apps.map { app in
            let installedOnTarget = targetIDs.contains(app.id)
            let installedOnSource = sourceIDs.contains(app.id)
            let selected: Bool
            if !previouslySelected.isEmpty {
                selected = previouslySelected.contains(app.id)
            } else if source != nil {
                selected = installedOnSource || installedOnTarget
            } else {
                selected = installedOnTarget
            }
            return LineupItem(
                app: app,
                installedOnTarget: installedOnTarget,
                installedOnSource: installedOnSource,
                selected: selected,
                completed: completed.contains(app.id)
            )
        }
    }

    func toggle(_ item: LineupItem) {
        guard let index = lineup.firstIndex(where: { $0.id == item.id }) else { return }
        lineup[index].selected.toggle()
        persistSelection()
    }

    @MainActor
    func openStore(for item: LineupItem) async {
        guard let target else { return }
        do {
            try await client.openChannelStore(ip: target.ip, contentID: item.app.channelID)
            statusMessage = "Opened \(item.app.name) in the Roku Store on the TV."
        } catch {
            errorMessage = "Could not open the Roku Store for \(item.app.name)."
        }
    }

    func startRelay(at appID: String? = nil) {
        persistSelection()
        if let appID, let index = selectedItems.firstIndex(where: { $0.id == appID }) {
            relayIndex = index
        } else {
            relayIndex = 0
        }
        typeOnTVText = ""
        statusMessage = nil
        path.append(.relay)
    }

    @MainActor
    func openOnTVAndSignIn() async {
        guard let target, let item = currentRelayItem else { return }
        errorMessage = nil
        statusMessage = "Opening \(item.app.name) on \(target.displayName)…"

        async let launch: Void = {
            do {
                if item.installedOnTarget {
                    try await client.launch(ip: target.ip, channelID: item.app.channelID)
                } else {
                    try await client.openChannelStore(ip: target.ip, contentID: item.app.channelID)
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = "The TV did not open \(item.app.name). You can still sign in on this phone."
                }
            }
        }()

        safariURL = item.app.activationURL
        await launch
        statusMessage = "Finish signing in on the Safari sheet, then tap Done."
    }

    @MainActor
    func markDone() {
        guard let target, let item = currentRelayItem else { return }
        store.mark(
            serialNumber: target.serialNumber,
            ip: target.ip,
            displayName: target.displayName,
            selectedAppIDs: selectedItems.map(\.id),
            completedAppID: item.id
        )
        if let index = lineup.firstIndex(where: { $0.id == item.id }) {
            lineup[index].completed = true
        }
        advanceRelay()
    }

    @MainActor
    func skip() {
        guard let target, let item = currentRelayItem else { return }
        store.mark(
            serialNumber: target.serialNumber,
            ip: target.ip,
            displayName: target.displayName,
            selectedAppIDs: selectedItems.map(\.id),
            skippedAppID: item.id
        )
        advanceRelay()
    }

    @MainActor
    func typeOnTV() async {
        guard let target else { return }
        let text = typeOnTVText
        guard !text.isEmpty else { return }
        isTypingOnTV = true
        defer { isTypingOnTV = false }
        do {
            try await client.typeText(text, ip: target.ip)
            statusMessage = "Typed on the TV."
        } catch {
            errorMessage = "Could not type on the TV."
        }
    }

    @MainActor
    func sendKey(_ key: String) async {
        guard let target else { return }
        do {
            try await client.sendKey(key, ip: target.ip)
            if key == "Backspace", !typeOnTVText.isEmpty {
                typeOnTVText.removeLast()
            }
        } catch {
            errorMessage = "Could not send that key to the TV."
        }
    }

    func persistSelection() {
        guard let target else { return }
        store.mark(
            serialNumber: target.serialNumber,
            ip: target.ip,
            displayName: target.displayName,
            selectedAppIDs: selectedItems.map(\.id)
        )
    }

    private func advanceRelay() {
        safariURL = nil
        typeOnTVText = ""
        statusMessage = nil
        errorMessage = nil
        if relayIndex + 1 < selectedItems.count {
            relayIndex += 1
        } else {
            path = []
        }
    }

    private func merge(discovered: [RokuDevice], existing: [RokuDevice]) -> [RokuDevice] {
        var byID: [String: RokuDevice] = [:]
        for device in existing + discovered {
            byID[device.id] = device
        }
        return byID.values.sorted {
            $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
        }
    }
}
