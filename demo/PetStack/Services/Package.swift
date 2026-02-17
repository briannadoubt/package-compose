// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Services",
    products: [
        .library(name: "CatService", targets: ["CatService"]),
        .library(name: "DogService", targets: ["DogService"])
    ],
    dependencies: [
        .package(path: "../Core/Network")
    ],
    targets: [
        .target(
            name: "CatService",
            dependencies: [
                .product(name: "Network", package: "Network")
            ]
        ),
        .target(
            name: "DogService",
            dependencies: [
                .product(name: "Network", package: "Network")
            ]
        )
    ]
)
