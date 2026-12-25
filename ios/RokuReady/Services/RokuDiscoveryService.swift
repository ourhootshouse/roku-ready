import Foundation

struct ScanProgress: Equatable {
    var completed: Int
    var total: Int

    var fraction: Double {
        guard total > 0 else { return 0 }
        return Double(completed) / Double(total)
    }
}

actor RokuDiscoveryService {
    private let client: RokuECPClient
    private let probeTimeout: TimeInterval
    private let maxConcurrent: Int

    init(
        client: RokuECPClient = RokuECPClient(),
        probeTimeout: TimeInterval = 0.8,
        maxConcurrent: Int = 64
    ) {
        self.client = client
        self.probeTimeout = probeTimeout
        self.maxConcurrent = maxConcurrent
    }

    func scanLocalSubnet(
        onProgress: @escaping @Sendable (ScanProgress) -> Void
    ) async -> (devices: [RokuDevice], localIP: String?) {
        guard let localIP = LocalNetwork.wifiIPv4Address() else {
            return ([], nil)
        }
        let candidates = Subnet.candidateIPv4Addresses(for: localIP)
        let devices = await scan(candidates: candidates, onProgress: onProgress)
        return (devices, localIP)
    }

    func scan(
        candidates: [String],
        onProgress: @escaping @Sendable (ScanProgress) -> Void
    ) async -> [RokuDevice] {
        let total = candidates.count
        onProgress(ScanProgress(completed: 0, total: total))

        return await withTaskGroup(of: RokuDevice?.self, returning: [RokuDevice].self) { group in
            var iterator = candidates.makeIterator()
            var inFlight = 0
            var completed = 0
            var found: [RokuDevice] = []

            func enqueue() {
                while inFlight < maxConcurrent, let ip = iterator.next() {
                    inFlight += 1
                    let timeout = probeTimeout
                    let client = self.client
                    group.addTask {
                        try? await client.fetchDeviceInfo(ip: ip, timeout: timeout)
                    }
                }
            }

            enqueue()

            for await device in group {
                inFlight -= 1
                completed += 1
                if let device {
                    found.append(device)
                }
                onProgress(ScanProgress(completed: completed, total: total))
                enqueue()
            }

            return found.sorted {
                $0.displayName.localizedCaseInsensitiveCompare($1.displayName) == .orderedAscending
            }
        }
    }

    func probe(ip: String) async -> RokuDevice? {
        try? await client.fetchDeviceInfo(ip: ip, timeout: 2)
    }
}
