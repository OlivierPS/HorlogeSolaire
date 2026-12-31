// swift-tools-version: 6.4

import PackageDescription

let package = Package(
    name: "SolarCore",
    platforms: [
        .iOS(.v18),
        .macOS(.v15),
    ],
    products: [
        .library(
            name: "SolarCore",
            targets: ["SolarCore"]
        ),
    ],
    targets: [
        .target(
            name: "SolarCore",
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
        .testTarget(
            name: "SolarCoreTests",
            dependencies: ["SolarCore"],
            resources: [
                .process("Resources"),
            ],
            swiftSettings: [
                .enableUpcomingFeature("ApproachableConcurrency"),
            ]
        ),
    ]
)
