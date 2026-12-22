// swift-tools-version:5.9

import PackageDescription

let package = Package(
    name: "1billion-swift",
    platforms: [.iOS(.v14), .macOS(.v11)],
    products: [.library(name: "OneBillionPush", targets: ["OneBillionPush"])],
    targets: [
        .target(name: "OneBillionPush"),
        .testTarget(name: "OneBillionPushTests", dependencies: ["OneBillionPush"]),
    ]
)
