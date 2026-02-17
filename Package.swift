// swift-tools-version: 6.2
// The swift-tools-version declares the minimum version of Swift required to build this package.

import PackageDescription

let package = Package(
    name: "package-compose",
    products: [
        .library(name: "PackageComposeCore", targets: ["PackageComposeCore"]),
        .executable(name: "package-compose", targets: ["package-compose"])
    ],
    targets: [
        .target(name: "PackageComposeCore"),
        .executableTarget(
            name: "package-compose",
            dependencies: ["PackageComposeCore"]
        ),
        .testTarget(
            name: "PackageComposeCoreTests",
            dependencies: ["PackageComposeCore"]
        )
    ]
)
