// swift-tools-version: 5.9
import PackageDescription
let package = Package(name: "LofiCore", platforms: [.macOS(.v14)], products: [
    .library(name: "LofiCore", targets: ["LofiCore"])
], targets: [.target(name: "LofiCore"), .testTarget(name: "LofiCoreTests", dependencies: ["LofiCore"])])
