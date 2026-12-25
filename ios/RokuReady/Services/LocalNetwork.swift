import Darwin
import Foundation
import Network
import Observation

enum LocalNetwork {
    static func wifiIPv4Address() -> String? {
        if let en0 = ipv4Address(interfaceName: "en0") {
            return en0
        }
        return firstPrivateIPv4Address()
    }

    static func ipv4Address(interfaceName: String) -> String? {
        addresses().first { $0.name == interfaceName }?.ip
    }

    static func firstPrivateIPv4Address() -> String? {
        addresses().first { isPrivateIPv4($0.ip) }?.ip
    }

    static func isPrivateIPv4(_ ip: String) -> Bool {
        if ip.hasPrefix("10.") { return true }
        if ip.hasPrefix("192.168.") { return true }
        if ip.hasPrefix("172.") {
            let parts = ip.split(separator: ".")
            if parts.count == 4, let second = Int(parts[1]), (16...31).contains(second) {
                return true
            }
        }
        return false
    }

    private static func addresses() -> [(name: String, ip: String)] {
        var results: [(String, String)] = []
        var ifaddr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddr) == 0, let first = ifaddr else { return [] }
        defer { freeifaddrs(ifaddr) }

        var pointer: UnsafeMutablePointer<ifaddrs>? = first
        while let current = pointer {
            let interface = current.pointee
            defer { pointer = interface.ifa_next }

            guard let addr = interface.ifa_addr, addr.pointee.sa_family == UInt8(AF_INET) else {
                continue
            }

            let name = String(cString: interface.ifa_name)
            var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            let result = getnameinfo(
                addr,
                socklen_t(addr.pointee.sa_len),
                &hostname,
                socklen_t(hostname.count),
                nil,
                0,
                NI_NUMERICHOST
            )
            guard result == 0 else { continue }
            let ip = String(cString: hostname)
            if ip != "127.0.0.1" {
                results.append((name, ip))
            }
        }
        return results
    }
}

@Observable
final class PathObserver {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "roku-ready.path")

    var isSatisfied = true
    var usesWiFi = true

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            DispatchQueue.main.async {
                self?.isSatisfied = path.status == .satisfied
                self?.usesWiFi = path.usesInterfaceType(.wifi) || path.usesInterfaceType(.wiredEthernet)
            }
        }
        monitor.start(queue: queue)
    }

    deinit {
        monitor.cancel()
    }
}
