#if os(iOS)
import ObjectiveC
import UIKit
import UserNotifications

/// Push for an iOS app: the permission, the token of the device, and the pushes.
///
/// It never talks to 1billion. Your app gives the `Device` to your backend, which has the API key.
@MainActor
public final class OneBillionPush: NSObject {
    public static let shared = OneBillionPush()

    /// The device, each time that Apple gives a token. A token can change: send it to your backend again.
    public var onDevice: ((Device) -> Void)? {
        didSet { devices.listener = onDevice }
    }

    /// A push that arrived with the app open.
    public var onReceived: ((PushNotification) -> Void)? {
        didSet { received.listener = onReceived }
    }

    /// A tap on a push, also the one that opened the app.
    public var onTapped: ((PushNotification) -> Void)? {
        didSet { tapped.listener = onTapped }
    }

    /// What iOS shows for a push that arrives with the app open.
    public var foreground: UNNotificationPresentationOptions = [.banner, .list, .sound, .badge]

    private let devices = Mailbox<Device>()
    private let received = Mailbox<PushNotification>()
    private let tapped = Mailbox<PushNotification>()
    private var waiting: [CheckedContinuation<Data, Error>] = []
    private weak var next: UNUserNotificationCenterDelegate?

    /// Call it before the end of `application(_:didFinishLaunchingWithOptions:)`. After that, iOS does not
    /// give the tap that opened the app. More than one call has no effect.
    public func start() {
        let center = UNUserNotificationCenter.current()

        if center.delegate !== self {
            next = center.delegate
            center.delegate = self
        }

        AppDelegateHook.install()
    }

    public func permission() async -> Permission {
        switch await UNUserNotificationCenter.current().notificationSettings().authorizationStatus {
        case .notDetermined: return .prompt
        case .denied: return .denied
        default: return .granted
        }
    }

    /// Asks the person. iOS asks one time only: after an answer, it gives the same one.
    public func requestPermission() async throws -> Permission {
        _ = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .badge, .sound])

        return await permission()
    }

    /// Asks for the permission when nobody answered yet, and gives the device. It is `nil` when the person
    /// said no, which is an answer and not an error.
    ///
    /// Call it at each start of the app too, when the permission is `granted`: it asks nothing then, and the
    /// token can be another one.
    public func register() async throws -> Device? {
        start()

        guard try await requestPermission() == .granted else { return nil }

        let token = try await withCheckedThrowingContinuation { continuation in
            waiting.append(continuation)

            if waiting.count == 1 {
                UIApplication.shared.registerForRemoteNotifications()
            }
        }

        return Device(token: token, sandbox: Self.isSandbox)
    }

    /// The sign-out: this device stops to receive. Remove its token in your backend too.
    public func unregister() {
        UIApplication.shared.unregisterForRemoteNotifications()
    }

    /// Only for an app that has these two methods in an app delegate of its own, and does not get here by
    /// itself (`UIApplicationDelegateAdaptor` of SwiftUI).
    public func didRegister(deviceToken: Data) {
        let continuations = waiting
        waiting = []

        continuations.forEach { $0.resume(returning: deviceToken) }
        devices.put(Device(token: deviceToken, sandbox: Self.isSandbox))
    }

    public func didFailToRegister(error: Error) {
        let continuations = waiting
        waiting = []

        continuations.forEach { $0.resume(throwing: error) }
    }

    static let isSandbox: Bool = {
        #if targetEnvironment(simulator)
        return true
        #else
        let path = Bundle.main.path(forResource: "embedded", ofType: "mobileprovision")

        return Provision.isSandbox(path.flatMap { FileManager.default.contents(atPath: $0) })
        #endif
    }()
}

extension OneBillionPush: UNUserNotificationCenterDelegate {
    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping @Sendable (UNNotificationPresentationOptions) -> Void
    ) {
        MainActor.assumeIsolated {
            guard let push = Self.push(notification) else {
                guard let show = next?.userNotificationCenter(_:willPresent:withCompletionHandler:) else { return completionHandler([]) }

                return show(center, notification, completionHandler)
            }

            received.put(push)
            completionHandler(foreground)
        }
    }

    nonisolated public func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping @Sendable () -> Void
    ) {
        MainActor.assumeIsolated {
            guard let push = Self.push(response.notification) else {
                guard let handle = next?.userNotificationCenter(_:didReceive:withCompletionHandler:) else { return completionHandler() }

                return handle(center, response, completionHandler)
            }

            if response.actionIdentifier == UNNotificationDefaultActionIdentifier {
                tapped.put(push)
            }

            completionHandler()
        }
    }

    /// `nil` for a local notification: it is of another part of the app.
    private static func push(_ notification: UNNotification) -> PushNotification? {
        guard notification.request.trigger is UNPushNotificationTrigger else { return nil }

        let content = notification.request.content

        return PushNotification(title: content.title, body: content.body, userInfo: content.userInfo)
    }
}

/// iOS gives the token only to the app delegate, which is not ours. So its class gets the two methods here.
/// One that the app has already runs too.
@MainActor
enum AppDelegateHook {
    private static var installed = false

    static func install() {
        guard !installed, let delegate = UIApplication.shared.delegate else { return }

        installed = true

        add(#selector(UIApplicationDelegate.application(_:didRegisterForRemoteNotificationsWithDeviceToken:)), to: delegate) { value in
            if let token = value as? Data { OneBillionPush.shared.didRegister(deviceToken: token) }
        }

        add(#selector(UIApplicationDelegate.application(_:didFailToRegisterForRemoteNotificationsWithError:)), to: delegate) { value in
            if let error = value as? NSError { OneBillionPush.shared.didFailToRegister(error: error) }
        }
    }

    private typealias Method = @convention(c) (AnyObject, Selector, UIApplication, AnyObject) -> Void

    private static func add(_ selector: Selector, to delegate: UIApplicationDelegate, _ handle: @escaping @MainActor (AnyObject) -> Void) {
        let type: AnyClass = Swift.type(of: delegate)
        let original = class_getInstanceMethod(type, selector).map { unsafeBitCast(method_getImplementation($0), to: Method.self) }

        let block: @convention(block) (AnyObject, UIApplication, AnyObject) -> Void = { target, application, value in
            MainActor.assumeIsolated { handle(value) }
            original?(target, selector, application, value)
        }

        class_replaceMethod(type, selector, imp_implementationWithBlock(block), "v@:@@")
    }
}
#endif
