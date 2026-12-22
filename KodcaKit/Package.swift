// swift-tools-version: 6.0
import PackageDescription

let package = Package(
    name: "KodcaKit",
    defaultLocalization: "tr",
    platforms: [.iOS(.v18), .macOS(.v14)],
    products: [.library(name: "KodcaKit", targets: ["KodcaKit"])],
    targets: [
        .target(name: "KodcaKit", resources: [.process("Resources")]),
        .testTarget(name: "KodcaKitTests", dependencies: ["KodcaKit"]),
    ]
)
