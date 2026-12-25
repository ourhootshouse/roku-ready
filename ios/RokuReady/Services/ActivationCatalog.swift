import Foundation

enum ActivationCatalog {
    static let apps: [ActivationApp] = [
        ActivationApp(
            id: "disneyplus",
            name: "Disney+",
            short: "D+",
            channelID: "291097",
            aliases: ["disney plus", "disney+", "disneyplus"],
            activationURL: URL(string: "https://www.disneyplus.com/begin")!,
            hint: "TV shows an 8-digit code. Enter it on the Disney+ Begin page."
        ),
        ActivationApp(
            id: "netflix",
            name: "Netflix",
            short: "N",
            channelID: "12",
            aliases: ["netflix"],
            activationURL: URL(string: "https://www.netflix.com/tv2")!,
            hint: "TV shows a code or QR. Confirm the matching code at netflix.com/tv2."
        ),
        ActivationApp(
            id: "max",
            name: "Max",
            short: "M",
            channelID: "61322",
            aliases: ["max", "hbo max", "hbomax"],
            activationURL: URL(string: "https://www.max.com/signin")!,
            hint: "TV shows a 6-character code. Enter it after opening Max sign-in."
        ),
        ActivationApp(
            id: "hulu",
            name: "Hulu",
            short: "H",
            channelID: "2285",
            aliases: ["hulu"],
            activationURL: URL(string: "https://www.hulu.com/activate")!,
            hint: "Choose Activate on a computer, then enter the TV code."
        ),
        ActivationApp(
            id: "prime",
            name: "Prime Video",
            short: "PV",
            channelID: "13",
            aliases: ["prime video", "amazon prime video", "amazon video"],
            activationURL: URL(string: "https://www.amazon.com/mytv")!,
            hint: "TV shows a 5–6 character code. Register the device on Amazon."
        ),
        ActivationApp(
            id: "appletv",
            name: "Apple TV+",
            short: "TV",
            channelID: "551012",
            aliases: ["apple tv", "apple tv plus", "apple tv+", "appletv"],
            activationURL: URL(string: "https://activate.apple.com/")!,
            hint: "Choose Sign In On Mobile Device, then enter the Apple code."
        ),
        ActivationApp(
            id: "peacock",
            name: "Peacock",
            short: "P",
            channelID: "593099",
            aliases: ["peacock", "peacock tv"],
            activationURL: URL(string: "https://www.peacocktv.com/tv")!,
            hint: "TV shows a code. Sign in and enter it on the Peacock activate page."
        ),
        ActivationApp(
            id: "paramount",
            name: "Paramount+",
            short: "P+",
            channelID: "31440",
            aliases: ["paramount plus", "paramount+", "paramount"],
            activationURL: URL(string: "https://www.paramountplus.com/roku")!,
            hint: "Roku shows a Paramount+ code. Enter it on the Roku activation page."
        ),
        ActivationApp(
            id: "youtube",
            name: "YouTube",
            short: "YT",
            channelID: "837",
            aliases: ["youtube"],
            activationURL: URL(string: "https://www.youtube.com/activate")!,
            hint: "TV shows a Google code. Enter it to connect YouTube."
        ),
        ActivationApp(
            id: "espn",
            name: "ESPN",
            short: "E",
            channelID: "34376",
            aliases: ["espn", "espn plus", "espn+"],
            activationURL: URL(string: "https://www.espn.com/activate")!,
            hint: "TV shows an ESPN code. Enter it, then sign in."
        ),
        ActivationApp(
            id: "spotify",
            name: "Spotify",
            short: "S",
            channelID: "22297",
            aliases: ["spotify", "spotify music"],
            activationURL: URL(string: "https://www.spotify.com/pair")!,
            hint: "Choose Log in with PIN, then enter the 6-digit TV code."
        ),
        ActivationApp(
            id: "youtubekids",
            name: "YouTube Kids",
            short: "YK",
            channelID: "60212",
            aliases: ["youtube kids", "youtubekids"],
            activationURL: URL(string: "https://www.youtube.com/activate")!,
            hint: "Sign in to YouTube, then pick the Kids profile on Who's watching?"
        ),
        ActivationApp(
            id: "pbskids",
            name: "PBS KIDS",
            short: "PBS",
            channelID: "23333",
            aliases: ["pbs kids", "pbskids", "pbs kids video"],
            activationURL: URL(string: "https://www.pbs.org/tv/")!,
            hint: "Open PBS KIDS Video, then enter the TV code on PBS.org/tv."
        ),
        ActivationApp(
            id: "tubi",
            name: "Tubi",
            short: "T",
            channelID: "41468",
            aliases: ["tubi", "tubi tv", "tubitv"],
            activationURL: URL(string: "https://tubitv.com/activate")!,
            hint: "TV shows a Tubi code. Enter it on the Tubi activate page."
        ),
        ActivationApp(
            id: "pluto",
            name: "Pluto TV",
            short: "PL",
            channelID: "74519",
            aliases: ["pluto tv", "pluto", "plutotv"],
            activationURL: URL(string: "https://pluto.tv/activate")!,
            hint: "TV shows a Pluto TV code. Enter it on the Pluto activate page."
        ),
    ]

    static let byID: [String: ActivationApp] = Dictionary(uniqueKeysWithValues: apps.map { ($0.id, $0) })
    static let byChannelID: [String: ActivationApp] = Dictionary(uniqueKeysWithValues: apps.map { ($0.channelID, $0) })

    static func match(channel: RokuChannel) -> ActivationApp? {
        if let byID = byChannelID[channel.id] {
            return byID
        }
        return match(appName: channel.name)
    }

    static func match(appName: String) -> ActivationApp? {
        let normalized = normalize(appName)
        guard !normalized.isEmpty else { return nil }

        if let exact = apps.first(where: { app in
            normalize(app.name) == normalized || app.aliases.contains(where: { normalize($0) == normalized })
        }) {
            return exact
        }

        var best: (app: ActivationApp, length: Int)?
        for app in apps {
            let names = [app.name] + app.aliases
            for alias in names {
                let candidate = normalize(alias)
                guard !candidate.isEmpty else { continue }
                if normalized.contains(candidate) || candidate.contains(normalized) {
                    if best == nil || candidate.count > best!.length {
                        best = (app, candidate.count)
                    }
                }
            }
        }
        return best?.app
    }

    static func matchedApps(in channels: [RokuChannel]) -> [ActivationApp] {
        var seen = Set<String>()
        var matched: [ActivationApp] = []
        for channel in channels {
            guard let app = match(channel: channel), !seen.contains(app.id) else { continue }
            seen.insert(app.id)
            matched.append(app)
        }
        return matched
    }

    static func installedIDs(in channels: [RokuChannel]) -> Set<String> {
        Set(matchedApps(in: channels).map(\.id))
    }

    static func normalize(_ name: String) -> String {
        let lowered = name.lowercased()
            .replacingOccurrences(of: "+", with: " plus ")
            .replacingOccurrences(of: "&", with: " and ")
        let scalars = lowered.unicodeScalars.map { scalar -> Character in
            CharacterSet.alphanumerics.contains(scalar) ? Character(scalar) : " "
        }
        return String(scalars)
            .split(separator: " ")
            .joined(separator: " ")
    }
}
