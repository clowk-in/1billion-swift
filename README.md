<p align="center">
  <a href="https://1billion.clowk.in">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://raw.githubusercontent.com/clowk-in/1billion-swift/main/.github/assets/logo-white.svg">
      <img src="https://raw.githubusercontent.com/clowk-in/1billion-swift/main/.github/assets/logo-color.svg" alt="1billion" height="64">
    </picture>
  </a>
</p>

<p align="center">
  <b>Push notifications on iOS, with 1billion.</b><br>
  The official SDK for Swift.
</p>

<p align="center">
  <a href="https://1billion.clowk.in"><b>Website</b></a> ·
  <a href="https://app.1billion.clowk.in"><b>Console</b></a> ·
  <a href="CHANGELOG.md"><b>Changelog</b></a>
</p>

> Push is in closed beta: it works only for the accounts that we turned on.

It asks for the permission, gives you the token of the device, and tells your app about each push and each tap,
also the tap that opened the app.

- **No dependencies, and no Firebase.** Only the frameworks of Apple.
- **No code in your app delegate for the token.** One call at the start.
- **It never talks to 1billion.** The API key stays in your backend, and your backend registers the token.
- **A "no" of the person is an answer**, not an error.

iOS 14 or newer. For a Tauri app, use [1billion-tauri](https://github.com/clowk-in/1billion-tauri), which has this SDK in it.

## Install

In Xcode: **File → Add Package Dependencies**, with `https://github.com/clowk-in/1billion-swift`. Or in `Package.swift`:

```swift
.package(url: "https://github.com/clowk-in/1billion-swift", branch: "main")
```

Then add **Push Notifications** in **Signing & Capabilities** of your app.

## Start

Call `start` before the end of the launch. Later, iOS does not give the tap that opened the app.

```swift
import OneBillionPush

func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    OneBillionPush.shared.start()

    return true
}
```

A SwiftUI app needs a delegate for it:

```swift
@main
struct MyApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var delegate // the class with the method above

    var body: some Scene {
        WindowGroup { ContentView() }
    }
}
```

## Ask for the permission

`register()` asks by itself, so most apps need nothing more. To show a screen of your own first, look at the answer and
ask when you want:

```swift
switch await OneBillionPush.shared.permission() {
case .prompt:
    // Nobody asked yet. Say why a push is useful, then ask:
    let answer = try await OneBillionPush.shared.requestPermission() // .granted or .denied
case .denied:
    // iOS does not ask again. Only the Settings app changes it:
    await UIApplication.shared.open(URL(string: UIApplication.openSettingsURLString)!)
case .granted:
    break
}
```

`requestPermission()` only asks, for alerts, sounds and badges. To get the token, call `register()`.

## Register the device

Call `register` after a tap of the person: iOS asks one time only.

```swift
if let device = try await OneBillionPush.shared.register() {
    try await backend.save(device) // token, platform and sandbox
}
```

Your backend knows who is signed in, and registers the device:

```bash
curl https://api.1billion.clowk.in/push/devices \
  -H "Authorization: Bearer $ONEBILLION_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"user_id": "user_42", "platform": "ios", "token": "<device.token>", "sandbox": true}'
```

`sandbox` is true for a build from Xcode, and false for TestFlight and the App Store. Send it always: Apple has a
server for each one.

A token can change. So call `register` at each start too, when `permission()` is `.granted`. It asks nothing then.

## Pushes and taps

```swift
OneBillionPush.shared.onReceived = { push in refreshBills() }
OneBillionPush.shared.onTapped = { push in open(bill: push.data["bill_id"]) }
```

Set them when your screen is ready: a tap from before waits for `onTapped`. iOS shows a push with the app open too;
change it with `OneBillionPush.shared.foreground`.

## Sign-out

Ask your backend to call `DELETE /push/devices` with the token, and call `OneBillionPush.shared.unregister()`. Without it,
the next person in this phone can get a push of the one before.

## All the calls

All are in `OneBillionPush.shared`, on the main actor.

### `start()`

Gets ready for the token and the taps. Call it one time, before the end of the launch. It asks the person nothing.

### `permission() async -> Permission`

What the person decided: `.granted`, `.denied` or `.prompt` (nobody asked yet). It asks nothing.

### `requestPermission() async throws -> Permission`

Shows the question of iOS, one time only. After an answer, it gives the same one and shows nothing.

### `register() async throws -> Device?`

Asks for the permission when nobody answered yet, and gives the `Device`, or `nil` when the person said no. It throws when
Apple gives no token, for example with no network or without the Push Notifications capability.

### `unregister()`

This device stops to receive. Call `register()` to start again.

### `onDevice: ((Device) -> Void)?`

Each token that Apple gives, also the one of `register()`. Use it to send every token to your backend from one place:

```swift
OneBillionPush.shared.onDevice = { device in
    Task { try? await backend.save(device) }
}
```

### `onReceived: ((PushNotification) -> Void)?`

A push that arrived with the app open.

### `onTapped: ((PushNotification) -> Void)?`

A tap on a push, also the one that opened the app.

### `foreground: UNNotificationPresentationOptions`

What iOS shows for a push that arrives with the app open. The default is `[.banner, .list, .sound, .badge]`. To show
nothing:

```swift
OneBillionPush.shared.foreground = []
```

### `didRegister(deviceToken:)` and `didFailToRegister(error:)`

Only for an app that has the two token methods in a delegate of its own: see "Good to know".

### The types

| Type | Fields |
|---|---|
| `Device` | `token`, `platform` (always `ios`), `sandbox`. It is `Codable` |
| `PushNotification` | `title`, `body`, `data` (`[String: String]`) |
| `Permission` | `.granted`, `.denied`, `.prompt` |

## Good to know

- **SwiftUI with `UIApplicationDelegateAdaptor`:** when your delegate has `didRegisterForRemoteNotificationsWithDeviceToken`
  of its own, call `OneBillionPush.shared.didRegister(deviceToken:)` in it, and `didFailToRegister(error:)` in the other one.
- **Another library with notifications:** iOS has one `UNUserNotificationCenter` delegate. `start` keeps the one before
  it, for the local notifications. A library that sets its own after `start` takes the taps from us.
- **iOS 27** stops an app with no scene life cycle. The [example](Example) has one.

## License

[MIT](LICENSE)
