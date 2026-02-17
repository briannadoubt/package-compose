// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "DomainKit",
    products: [
        .library(name: "DomainKit", targets: ["Fetcher"])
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
