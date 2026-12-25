import Foundation

enum RokuECPError: Error {
    case badURL
    case badResponse
    case httpStatus(Int)
}

struct RokuECPClient {
    var session: URLSession

    init(session: URLSession = .rokuReady) {
        self.session = session
    }

    func fetchDeviceInfo(ip: String, timeout: TimeInterval = 2) async throws -> RokuDevice {
        guard let url = RokuECPURL.deviceInfo(ip: ip) else { throw RokuECPError.badURL }
        let data = try await get(url, timeout: timeout)
        guard let device = RokuXMLParser.parseDeviceInfo(data, ip: ip) else {
            throw RokuECPError.badResponse
        }
        return device
    }

    func fetchApps(ip: String, timeout: TimeInterval = 3) async throws -> [RokuChannel] {
        guard let url = RokuECPURL.apps(ip: ip) else { throw RokuECPError.badURL }
        let data = try await get(url, timeout: timeout)
        return RokuXMLParser.parseApps(data)
    }

    func launch(ip: String, channelID: String) async throws {
        guard let url = RokuECPURL.launch(ip: ip, channelID: channelID) else { throw RokuECPError.badURL }
        try await post(url)
    }

    func openChannelStore(ip: String, contentID: String) async throws {
        guard let url = RokuECPURL.channelStore(ip: ip, contentID: contentID) else { throw RokuECPError.badURL }
        try await post(url)
    }

    func sendKey(_ key: String, ip: String) async throws {
        guard let url = RokuECPURL.keypress(ip: ip, key: key) else { throw RokuECPError.badURL }
        try await post(url)
    }

    func typeLiteral(_ character: Character, ip: String) async throws {
        guard let url = RokuECPURL.literalKeypress(ip: ip, character: character) else {
            throw RokuECPError.badURL
        }
        try await post(url)
    }

    func typeText(_ text: String, ip: String) async throws {
        for character in text {
            try await typeLiteral(character, ip: ip)
            try await Task.sleep(nanoseconds: 35_000_000)
        }
    }

    private func get(_ url: URL, timeout: TimeInterval) async throws -> Data {
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.timeoutInterval = timeout
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let (data, response) = try await session.data(for: request)
        try validate(response)
        return data
    }

    private func post(_ url: URL) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 4
        request.httpBody = Data()
        let (_, response) = try await session.data(for: request)
        try validate(response)
    }

    private func validate(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse else { throw RokuECPError.badResponse }
        guard (200..<300).contains(http.statusCode) else { throw RokuECPError.httpStatus(http.statusCode) }
    }
}

extension URLSession {
    static let rokuReady: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 1.0
        configuration.timeoutIntervalForResource = 2.0
        configuration.waitsForConnectivity = false
        configuration.allowsCellularAccess = false
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        return URLSession(configuration: configuration)
    }()
}
