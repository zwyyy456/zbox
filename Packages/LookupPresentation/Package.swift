// swift-tools-version: 6.0
import PackageDescription
let package = Package(name: "LookupPresentation", platforms: [.macOS(.v14), .iOS(.v17)], products: [
    .library(name: "LookupPresentation", targets: ["LookupPresentation"]),
    .library(name: "TranslationServices", targets: ["TranslationServices"])
], targets: [
    .target(name: "LookupPresentation", resources: [.process("Resources")]),
    .target(name: "TranslationServices"),
    .testTarget(name: "LookupPresentationTests", dependencies: ["LookupPresentation", "TranslationServices"])
])
