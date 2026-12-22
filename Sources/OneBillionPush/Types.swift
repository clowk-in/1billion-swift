import Foundation

public let oneBillionPushVersion = "0.0.0"

/// What the person decided about notifications.
public enum Permission: String, Sendable {
    case granted
    case denied
    /// Nobody asked yet.
    case prompt
}

/// The device, as your backend registers it: `POST /push/devices` takes these fields and a `user_id`.
public struct Device: Codable, Equatable, Sendable {
    public let token: String
    public let platform: String
    /// A development build: Apple has another server for it.
    public let sandbox: Bool

    init(token: Data, sandbox: Bool) {
        self.token = token.map { String(format: "%02x", $0) }.joined()
        self.platform = "ios"
        self.sandbox = sandbox
    }
}

/// A push, as `POST /push` got it.
public struct PushNotification: Codable, Equatable, Sendable {
    public let title: String
    public let body: String
    public let data: [String: String]

    init(title: String, body: String, userInfo: [AnyHashable: Any]) {
        self.title = title
        self.body = body

        var data: [String: String] = [:]

        for (key, value) in userInfo {
            if let key = key as? String, key != "aps", let value = value as? String {
                data[key] = value
            }
        }

        self.data = data
    }
}

/// Keeps the events until somebody listens: a tap can open the app before its first screen is ready.
final class Mailbox<Event> {
    private var kept: [Event] = []

    var listener: ((Event) -> Void)? {
        didSet {
            guard let listener else { return }

            let events = kept
            kept = []

            events.forEach(listener)
        }
    }

    func put(_ event: Event) {
        guard let listener else {
            kept.append(event)

            return
        }

        listener(event)
    }
}

enum Provision {
    /// If a build talks to the sandbox of Apple. Only a development profile says so: a build of
    /// TestFlight or of the App Store has no profile in it, and that is production.
    static func isSandbox(_ profile: Data?) -> Bool {
        guard
            let profile,
            let start = profile.range(of: Data("<?xml".utf8)),
            let end = profile.range(of: Data("</plist>".utf8), in: start.lowerBound..<profile.endIndex),
            let plist = try? PropertyListSerialization.propertyList(from: profile[start.lowerBound..<end.upperBound], format: nil) as? [String: Any],
            let entitlements = plist["Entitlements"] as? [String: Any]
        else { return false }

        return entitlements["aps-environment"] as? String == "development"
    }
}
