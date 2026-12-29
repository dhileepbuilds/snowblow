// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SnowballGame",
    platforms: [
        .macOS("26.0")
    ],
    products: [
        .executable(name: "SnowballGame", targets: ["SnowballGame"])
    ],
    targets: [
        .executableTarget(
            name: "SnowballGame",
            path: "Sources/SnowballGame"
        ),
        .testTarget(
            name: "SnowballGameTests",
            dependencies: ["SnowballGame"],
            path: "Tests/SnowballGameTests"
        )
    ]
)
