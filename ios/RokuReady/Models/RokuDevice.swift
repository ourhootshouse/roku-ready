import Foundation

struct RokuDevice: Identifiable, Hashable, Codable {
    var ip: String
    var serialNumber: String
    var friendlyDeviceName: String
    var userDeviceName: String
    var modelName: String

    var id: String { serialNumber.isEmpty ? ip : serialNumber }

    var displayName: String {
        let user = userDeviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !user.isEmpty { return user }
        let friendly = friendlyDeviceName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !friendly.isEmpty { return friendly }
        if !modelName.isEmpty { return modelName }
        return ip
    }
}

struct RokuChannel: Identifiable, Hashable, Codable {
    var id: String
    var name: String
    var version: String
}
