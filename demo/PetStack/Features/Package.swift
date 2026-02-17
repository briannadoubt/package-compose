// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "Features",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "PetsFeature", targets: ["PetsFeature"])
    ],
    dependencies: [
        .package(path: "../FeatureLayer")
    ],
    targets: [
        .target(
            name: "PetsFeature",
            dependencies: [
                .product(name: "FeatureLayer", package: "FeatureLayer")
            ]
        )
    ]
)
