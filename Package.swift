// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "PandaSwift",
    platforms: [
        .macOS(.v13),
    ],
    products: [
        .library(
            name: "PandaSwift",
            targets: ["PandaSwift"]
        ),
    ],
    targets: [
        .target(
            name: "PandaSwift",
            dependencies: []
        ),
        .testTarget(
            name: "PandaSwiftTests",
            dependencies: ["PandaSwift"],
            resources: [
                .process("Resources")
            ]
        ),
        .testTarget(
            name: "PandaSwiftParityTests",
            dependencies: ["PandaSwift"],
            exclude: ["pandas_cases"],
            resources: [
                .process("expected")
            ]
        ),
        .executableTarget(
            name: "PandaSwiftDemo",
            dependencies: ["PandaSwift"]
        ),
        .executableTarget(
            name: "PandaSwiftBenchmarks",
            dependencies: ["PandaSwift"]
        ),
    ]
)
