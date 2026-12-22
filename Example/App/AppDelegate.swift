import OneBillionPush
import UIKit

/// The smallest app with push: a button, the device, the last push and the last tap.
@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        OneBillionPush.shared.start()

        return true
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        guard let scene = scene as? UIWindowScene else { return }

        window = UIWindow(windowScene: scene)
        window?.rootViewController = Screen()
        window?.makeKeyAndVisible()
    }
}

final class Screen: UIViewController {
    private let status = UILabel()
    private let received = UILabel()
    private let tapped = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()

        let button = UIButton(type: .system, primaryAction: UIAction(title: "Register") { [weak self] _ in self?.register() })

        status.text = "ready"
        status.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [button, status, received, tapped])
        stack.axis = .vertical
        stack.spacing = 24
        stack.translatesAutoresizingMaskIntoConstraints = false

        view.backgroundColor = .systemBackground
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
        ])

        OneBillionPush.shared.onReceived = { [weak self] push in self?.received.text = "received \(push.title) \(push.data)" }
        OneBillionPush.shared.onTapped = { [weak self] push in self?.tapped.text = "tapped \(push.title) \(push.data)" }
    }

    private func register() {
        Task {
            do {
                guard let device = try await OneBillionPush.shared.register() else {
                    status.text = "denied"

                    return
                }

                // Here an app sends the device to its backend.
                status.text = "device \(device.token) sandbox \(device.sandbox)"
            } catch {
                status.text = "error \(error.localizedDescription)"
            }
        }
    }
}
