// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "AccessPulseAccessibilityKit",
    platforms: [
        .iOS(.v17),
        .macOS(.v14)
    ],
    products: [
        .library(
            name: "AccessPulseAccessibilityKit",
            targets: ["AccessPulseAccessibilityKit"]
        )
    ],
    targets: [
        .target(
            name: "AccessPulseAccessibilityKit"
        ),
        .testTarget(
            name: "AccessPulseAccessibilityKitTests",
            dependencies: ["AccessPulseAccessibilityKit"]
        )
    ]
)
