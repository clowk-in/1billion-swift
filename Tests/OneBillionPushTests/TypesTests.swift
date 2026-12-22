import XCTest

@testable import OneBillionPush

final class TypesTests: XCTestCase {
    func testDeviceIsWhatTheAPITakes() throws {
        let device = Device(token: Data([0x00, 0xA1, 0xFF]), sandbox: true)
        let json = try JSONSerialization.jsonObject(with: JSONEncoder().encode(device)) as? NSDictionary

        XCTAssertEqual(json, ["token": "00a1ff", "platform": "ios", "sandbox": true])
    }

    func testPushHasOnlyTheDataOfTheApp() {
        let push = PushNotification(title: "Conta", body: "Vence", userInfo: ["aps": ["badge": 1], "bill": "b1", "other": 2, 3: "x"])

        XCTAssertEqual(push.data, ["bill": "b1"])
    }

    func testMailboxKeepsTheEventsUntilSomebodyListens() {
        let box = Mailbox<Int>()
        var got: [Int] = []

        box.put(1)
        box.put(2)
        box.listener = { got.append($0) }
        box.put(3)

        XCTAssertEqual(got, [1, 2, 3])

        box.listener = nil
        box.put(4)
        box.listener = { got.append($0) }

        XCTAssertEqual(got, [1, 2, 3, 4])
    }

    func testOnlyADevelopmentProfileIsSandbox() {
        func profile(_ environment: String) -> Data {
            let plist = """
            <?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><dict><key>Entitlements</key><dict>\
            <key>aps-environment</key><string>\(environment)</string></dict></dict></plist>
            """

            return Data([0x30, 0x82, 0xFF]) + Data(plist.utf8) + Data([0x00, 0xFE])
        }

        XCTAssertTrue(Provision.isSandbox(profile("development")))
        XCTAssertFalse(Provision.isSandbox(profile("production")))
        XCTAssertFalse(Provision.isSandbox(Data("<?xml no end".utf8)))
        XCTAssertFalse(Provision.isSandbox(nil))
    }
}
