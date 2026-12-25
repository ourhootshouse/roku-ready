import Foundation

enum RokuECPURL {
    static let port = 8060
    static let channelStoreID = "11"

    static func deviceInfo(ip: String) -> URL? {
        url(ip: ip, path: "/query/device-info")
    }

    static func apps(ip: String) -> URL? {
        url(ip: ip, path: "/query/apps")
    }

    static func launch(ip: String, channelID: String) -> URL? {
        url(ip: ip, path: "/launch/\(channelID)")
    }

    static func channelStore(ip: String, contentID: String) -> URL? {
        url(ip: ip, path: "/launch/\(channelStoreID)", query: "contentID=\(contentID)")
    }

    static func keypress(ip: String, key: String) -> URL? {
        url(ip: ip, path: "/keypress/\(key)")
    }

    static func literalKeypress(ip: String, character: Character) -> URL? {
        let raw = String(character)
        let encoded = raw.addingPercentEncoding(withAllowedCharacters: litAllowed) ?? raw
        return url(ip: ip, path: "/keypress/Lit_\(encoded)")
    }

    static func encodeLiteral(_ character: Character) -> String {
        let raw = String(character)
        return raw.addingPercentEncoding(withAllowedCharacters: litAllowed) ?? raw
    }

    private static let litAllowed: CharacterSet = {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return allowed
    }()

    private static func url(ip: String, path: String, query: String? = nil) -> URL? {
        var components = URLComponents()
        components.scheme = "http"
        components.host = ip
        components.port = port
        components.percentEncodedPath = path
        components.percentEncodedQuery = query
        return components.url
    }
}
