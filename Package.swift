// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "gyeol",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "GyeolCore",
            targets: ["GyeolCore"]
        )
    ],
    targets: [
        .target(
            name: "GyeolCore"
        ),
        .testTarget(
            name: "GyeolCoreTests",
            dependencies: ["GyeolCore"]
        )
    ]
)
