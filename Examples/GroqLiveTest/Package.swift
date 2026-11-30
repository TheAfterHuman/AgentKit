// swift-tools-version: 6.4
// The swift-tools-version declares the minimum version of Swift required to build this package.

// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "GroqLiveTest",
    platforms: [
        .macOS(.v13)
    ],
    dependencies: [
        .package(
            name: "AgentKit",
            path: "../../Packages/AgentKit"
        )
    ],
    targets: [
        .executableTarget(
            name: "GroqLiveTest",
            dependencies: [
                .product(name: "AgentKit", package: "AgentKit")
            ]
        )
    ]
)
