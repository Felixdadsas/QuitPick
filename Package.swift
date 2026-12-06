// swift-tools-version: 5.9
// The Mac app is QuitPick.xcodeproj. This package builds the same core
// sources so `swift test` can check the quit policy without Xcode.
import PackageDescription

let package = Package(
    name: "QuitPickCore",
    products: [
        .library(name: "QuitPickCore", targets: ["QuitPickCore"]),
    ],
    targets: [
        .target(name: "QuitPickCore"),
        .testTarget(
            name: "QuitPickCoreTests",
            dependencies: ["QuitPickCore"]
        ),
    ]
)
