// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "ShortcutExplainer",
    platforms: [
        .macOS(.v13)
    ],
    products: [
        .library(
            name: "ShortcutExplainerCore",
            targets: ["ShortcutExplainerCore"]
        ),
        .executable(
            name: "ShortcutExplainerMac",
            targets: ["ShortcutExplainerMac"]
        )
    ],
    targets: [
        .target(
            name: "ShortcutExplainerCore",
            resources: [
                .process("Resources")
            ]
        ),
        .executableTarget(
            name: "ShortcutExplainerMac",
            dependencies: ["ShortcutExplainerCore"]
        ),
        .testTarget(
            name: "ShortcutExplainerCoreTests",
            dependencies: ["ShortcutExplainerCore"]
        ),
        .testTarget(
            name: "ShortcutExplainerMacTests",
            dependencies: ["ShortcutExplainerCore", "ShortcutExplainerMac"]
        )
    ]
)
