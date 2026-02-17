// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "PresentationLayer",
    platforms: [.macOS(.v13)],
    products: [
        .library(name: "PresentationLayer", targets: ["PresentationLayer"])
    ],
    dependencies: [
        .package(path: "../Features")
    ],
    targets: [
        .target(
            name: "PresentationLayer",
            dependencies: [
                .product(name: "PetsFeature", package: "Features")
            ]
        )
    ]
)
