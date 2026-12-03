// swift-tools-version: 6.0

import PackageDescription

let package = Package(
    name: "ZentoShared",
    platforms: [.macOS(.v14), .iOS(.v17)],
    products: [
        .library(name: "LookupPresentation", targets: ["LookupPresentation"]),
        .library(name: "TranslationServices", targets: ["TranslationServices"]),
        .library(name: "FlashDictIntegrationKit", targets: ["FlashDictIntegrationKit"]),
        .library(name: "FlashDictIntegrationContracts", targets: ["FlashDictIntegrationContracts"])
    ],
    targets: [
        .target(
            name: "LookupPresentation",
            path: "Packages/LookupPresentation/Sources/LookupPresentation",
            resources: [.process("Resources")]
        ),
        .target(
            name: "TranslationServices",
            path: "Packages/LookupPresentation/Sources/TranslationServices"
        ),
        .target(
            name: "FlashDictIntegrationContracts",
            path: "Packages/FlashDictIntegrationContracts/Sources/FlashDictIntegrationContracts"
        ),
        .target(
            name: "FlashDictIntegrationKit",
            dependencies: ["FlashDictIntegrationContracts"],
            path: "Packages/FlashDictIntegrationKit/Sources/FlashDictIntegrationKit"
        ),
        .testTarget(
            name: "LookupPresentationTests",
            dependencies: ["LookupPresentation", "TranslationServices"],
            path: "Packages/LookupPresentation/Tests/LookupPresentationTests"
        ),
        .testTarget(
            name: "FlashDictIntegrationKitTests",
            dependencies: ["FlashDictIntegrationKit", "FlashDictIntegrationContracts"],
            path: "Packages/FlashDictIntegrationKit/Tests/FlashDictIntegrationKitTests"
        )
    ]
)
