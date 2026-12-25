import Foundation

struct ActivationApp: Identifiable, Hashable {
    let id: String
    let name: String
    let short: String
    let channelID: String
    let aliases: [String]
    let activationURL: URL
    let hint: String
}

struct LineupItem: Identifiable, Hashable {
    var app: ActivationApp
    var installedOnTarget: Bool
    var installedOnSource: Bool
    var selected: Bool
    var completed: Bool

    var id: String { app.id }

    var missingFromTarget: Bool { !installedOnTarget }

    var onSourceOnly: Bool { installedOnSource && !installedOnTarget }
}
