import Foundation

enum Subnet {
    /// Hosts 1...254 on the same /24 as `ipv4`, excluding the phone itself.
    static func candidateIPv4Addresses(for ipv4: String) -> [String] {
        let parts = ipv4.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4,
              parts.allSatisfy({ part in
                  guard let value = Int(part), (0...255).contains(value) else { return false }
                  return String(value) == part || part == "0"
              })
        else {
            return []
        }

        let prefix = parts.prefix(3).joined(separator: ".")
        let selfHost = String(parts[3])
        return (1...254).compactMap { host in
            let value = String(host)
            return value == selfHost ? nil : "\(prefix).\(value)"
        }
    }

    static func isValidIPv4(_ value: String) -> Bool {
        let parts = value.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 4 else { return false }
        return parts.allSatisfy { part in
            guard let number = Int(part), (0...255).contains(number) else { return false }
            return String(number) == part || part == "0"
        }
    }
}
