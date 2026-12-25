import Foundation

enum RokuXMLParser {
    static func parseDeviceInfo(_ data: Data, ip: String) -> RokuDevice? {
        let collector = DeviceInfoCollector()
        let parser = XMLParser(data: data)
        parser.delegate = collector
        guard parser.parse(), collector.sawDeviceInfo else { return nil }

        let serial = collector.values["serial-number"] ?? ""
        let friendly = collector.values["friendly-device-name"] ?? ""
        let user = collector.values["user-device-name"] ?? ""
        let model = collector.values["model-name"] ?? collector.values["friendly-model-name"] ?? ""
        guard !serial.isEmpty || !friendly.isEmpty || !user.isEmpty || !model.isEmpty else {
            return nil
        }

        return RokuDevice(
            ip: ip,
            serialNumber: serial,
            friendlyDeviceName: friendly,
            userDeviceName: user,
            modelName: model
        )
    }

    static func parseApps(_ data: Data) -> [RokuChannel] {
        let collector = AppsCollector()
        let parser = XMLParser(data: data)
        parser.delegate = collector
        guard parser.parse() else { return [] }
        return collector.apps
    }
}

private final class DeviceInfoCollector: NSObject, XMLParserDelegate {
    var values: [String: String] = [:]
    var sawDeviceInfo = false
    private var currentElement = ""
    private var currentText = ""

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        if elementName == "device-info" {
            sawDeviceInfo = true
        }
        currentElement = elementName
        currentText = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        currentText += string
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        let trimmed = currentText.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
            values[elementName] = trimmed
        }
        currentElement = ""
        currentText = ""
    }
}

private final class AppsCollector: NSObject, XMLParserDelegate {
    var apps: [RokuChannel] = []
    private var currentID = ""
    private var currentVersion = ""
    private var currentName = ""
    private var inApp = false

    func parser(
        _ parser: XMLParser,
        didStartElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?,
        attributes attributeDict: [String: String] = [:]
    ) {
        guard elementName == "app" else { return }
        inApp = true
        currentID = attributeDict["id"] ?? ""
        currentVersion = attributeDict["version"] ?? ""
        currentName = ""
    }

    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if inApp {
            currentName += string
        }
    }

    func parser(
        _ parser: XMLParser,
        didEndElement elementName: String,
        namespaceURI: String?,
        qualifiedName qName: String?
    ) {
        guard elementName == "app" else { return }
        let name = currentName.trimmingCharacters(in: .whitespacesAndNewlines)
        if !currentID.isEmpty {
            apps.append(RokuChannel(id: currentID, name: name, version: currentVersion))
        }
        inApp = false
        currentID = ""
        currentVersion = ""
        currentName = ""
    }
}
