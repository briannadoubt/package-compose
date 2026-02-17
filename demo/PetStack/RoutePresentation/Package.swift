// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "RoutePresentation",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "RoutePresentation", targets: ["RoutePresentation"])
    ],
    dependencies: [
        .package(path: "../Features")
    ],
    targets: [
        .target(
            name: "RoutePresentation",
            dependencies: [
                .product(name: "PetsFeature", package: "Features")
            ]
        )
    ]
)
