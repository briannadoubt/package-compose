// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "FeatureKit",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "FeatureKit", targets: ["FeatureKit"])
    ],
    dependencies: [
        .package(path: "../Domains"),
        .package(path: "../Core/Components")
    ],
    targets: [
        .target(
            name: "FeatureKit",
            dependencies: [
                .product(name: "CatDomain", package: "Domains"),
                .product(name: "DogDomain", package: "Domains"),
                .product(name: "Components", package: "Components")
            ]
        )
    ]
)
