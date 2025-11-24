// swift-tools-version: 6.1
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "default-input-sound",
    platforms: [.macOS(.v14)],
    products: [
        .executable(name: "default-input-sound", targets: ["default-input-sound"]),
        .executable(name: "AudioDevicePriority", targets: ["AudioDevicePriorityApp"])
    ],
    targets: [
        // 命令行工具
        .executableTarget(
            name: "default-input-sound",
            dependencies: ["AudioCore"],
            path: "Sources/CLI"
        ),

        // GUI 应用
        .executableTarget(
            name: "AudioDevicePriorityApp",
            dependencies: ["AudioCore"],
            path: "Sources/App"
        ),

        // 共享的核心模块
        .target(
            name: "AudioCore",
            path: "Sources/Core"
        )
    ]
)
