// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DomainLayer",
    products: [
        .library(name: "DomainLayer", targets: ["Fetcher"])
    ],
    dependencies: [
        .package(path: "../Core/Network")
    ],
    targets: [
        .target(
            name: "Fetcher",
            dependencies: [
                .product(name: "Network", package: "Network")
            ]
        )
    ]
)
