// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FeatureLayer",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "FeatureLayer", targets: ["FeatureLayer"])
    ],
    dependencies: [
        .package(path: "../Domains"),
        .package(path: "../Core/Components")
    ],
    targets: [
        .target(
            name: "FeatureLayer",
            dependencies: [
                .product(name: "CatDomain", package: "Domains"),
                .product(name: "DogDomain", package: "Domains"),
                .product(name: "Components", package: "Components")
            ]
        )
    ]
)
