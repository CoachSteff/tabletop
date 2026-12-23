// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "TabletopKit",
    platforms: [.macOS(.v15), .iOS(.v18)],
    products: [
        .library(name: "TabletopKit", targets: ["TabletopKit"])
    ],
    targets: [
        .target(name: "TabletopKit"),
        .testTarget(name: "TabletopKitTests", dependencies: ["TabletopKit"], exclude: ["Fixtures"])
    ]
)
