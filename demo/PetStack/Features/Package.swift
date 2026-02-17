// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Features",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "PetsFeature", targets: ["PetsFeature"])
    ],
    dependencies: [
        .package(path: "../FeatureKit")
    ],
    targets: [
        .target(
            name: "PetsFeature",
            dependencies: [
                .product(name: "FeatureKit", package: "FeatureKit")
            ]
        )
    ]
)
