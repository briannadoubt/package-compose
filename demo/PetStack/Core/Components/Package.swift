// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Components",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "Components", targets: ["Components"])
    ],
    targets: [
        .target(name: "Components")
    ]
)
