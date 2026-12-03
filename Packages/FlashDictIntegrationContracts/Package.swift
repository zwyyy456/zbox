// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "FlashDictIntegrationContracts",
    platforms: [.iOS(.v17), .macOS(.v14)],
    products: [
        .library(
            name: "FlashDictIntegrationContracts",
            targets: ["FlashDictIntegrationContracts"]
        )
    ],
    targets: [
        .target(name: "FlashDictIntegrationContracts")
    ]
)
