// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "CmuxSidecarChatUI",
    defaultLocalization: "en",
    platforms: [
        .macOS(.v14),
    ],
    products: [
        .library(
            name: "CmuxSidecarChatUI",
            targets: ["CmuxSidecarChatUI"]
        ),
    ],
    dependencies: [
        .package(path: "../CmuxSidecarChat"),
    ],
    targets: [
        .target(
            name: "CmuxSidecarChatUI",
            dependencies: [
                .product(name: "CmuxSidecarChat", package: "CmuxSidecarChat"),
            ],
            resources: [
                .process("Resources"),
            ]
        ),
        .testTarget(
            name: "CmuxSidecarChatUITests",
            dependencies: ["CmuxSidecarChatUI"]
        ),
    ]
)
