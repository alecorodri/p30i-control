// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "P30iShared",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "P30iShared", targets: ["P30iShared"])
    ],
    targets: [
        .target(name: "P30iShared"),
        .testTarget(name: "P30iSharedTests", dependencies: ["P30iShared"]),
    ]
)
