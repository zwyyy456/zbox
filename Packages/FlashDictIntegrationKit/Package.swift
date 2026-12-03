// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "FlashDictIntegrationKit",
    platforms: [.macOS(.v14)],
    products: [
        .library(
            name: "FlashDictIntegrationKit",
            targets: ["FlashDictIntegrationKit"]
        )
    ],
    dependencies: [
        .package(path: "../FlashDictIntegrationContracts")
    ],
    targets: [
        .target(
            name: "FlashDictIntegrationKit",
            dependencies: [
                .product(
                    name: "FlashDictIntegrationContracts",
                    package: "FlashDictIntegrationContracts"
                )
            ]
        ),
        .testTarget(
            name: "FlashDictIntegrationKitTests",
            dependencies: [
                "FlashDictIntegrationKit",
                .product(
                    name: "FlashDictIntegrationContracts",
                    package: "FlashDictIntegrationContracts"
                )
            ]
        )
    ]
)
