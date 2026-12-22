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

## Register the device

Say first why a push is useful, and call `register` after a tap of the person: iOS asks one time only.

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

| Call | What |
|---|---|
| `start()` | gets ready for the token and the taps |
| `permission()` | `.granted`, `.denied` or `.prompt` |
| `requestPermission()` | asks the person, and gives the same answers |
| `register()` | asks when needed, and gives a `Device` or `nil` |
| `unregister()` | this device stops to receive |
| `onDevice` | each token that Apple gives |
| `onReceived`, `onTapped` | a `PushNotification`: `title`, `body` and `data` |

## Good to know

- **SwiftUI with `UIApplicationDelegateAdaptor`:** when your delegate has `didRegisterForRemoteNotificationsWithDeviceToken`
  of its own, call `OneBillionPush.shared.didRegister(deviceToken:)` in it, and `didFailToRegister(error:)` in the other one.
- **Another library with notifications:** iOS has one `UNUserNotificationCenter` delegate. `start` keeps the one before
  it, for the local notifications. A library that sets its own after `start` takes the taps from us.
- **iOS 27** stops an app with no scene life cycle. The [example](Example) has one.

## License

[MIT](LICENSE)
