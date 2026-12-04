// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "SecretGrabber",
    platforms: [.macOS(.v14)],
    targets: [
        .target(name: "SecretGrabberCore"),
        .executableTarget(
            name: "SecretGrabber",
            dependencies: ["SecretGrabberCore"]
        ),
        .testTarget(
            name: "SecretGrabberCoreTests",
            dependencies: ["SecretGrabberCore"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
