// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CmuxSidecarChat",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "CmuxSidecarChat",
            targets: ["CmuxSidecarChat"]
        ),
    ],
    targets: [
        .target(name: "CmuxSidecarChat"),
        .testTarget(
            name: "CmuxSidecarChatTests",
            dependencies: ["CmuxSidecarChat"]
        ),
    ]
)
