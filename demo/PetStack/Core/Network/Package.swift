// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Network",
    products: [
        .library(name: "Network", targets: ["Network"])
    ],
    targets: [
        .target(name: "Network")
    ]
)
