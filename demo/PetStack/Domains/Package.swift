// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Domains",
    products: [
        .library(name: "CatDomain", targets: ["CatDomain"]),
        .library(name: "DogDomain", targets: ["DogDomain"])
    ],
    dependencies: [
        .package(path: "../Services"),
        .package(path: "../DomainKit")
    ],
    targets: [
        .target(
            name: "CatDomain",
            dependencies: [
                .product(name: "CatService", package: "Services"),
                .product(name: "DomainKit", package: "DomainKit")
            ]
        ),
        .target(
            name: "DogDomain",
            dependencies: [
                .product(name: "DogService", package: "Services"),
                .product(name: "DomainKit", package: "DomainKit")
            ]
        )
    ]
)
