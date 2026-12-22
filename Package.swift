// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "CerocomaRKIT",
    platforms: [
        .macOS(.v12),
        .iOS(.v15),
        .tvOS(.v15),
        .watchOS(.v8),
    ],
    products: [
        .library(name: "CerocomaRKIT", targets: ["CerocomaRKIT"])
    ],
    targets: [
        .target(name: "CerocomaRKIT"),
        .testTarget(name: "CerocomaRKITTests", dependencies: ["CerocomaRKIT"]),
    ]
)
