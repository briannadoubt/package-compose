// swift-tools-version: 6.2
import PackageDescription

let package = Package(
    name: "PetsApp",
    platforms: [.macOS(.v13)],
    products: [
        .executable(name: "PetsApp", targets: ["PetsApp"])
    ],
    dependencies: [
        .package(path: "../RoutePresentation")
    ],
    targets: [
        .executableTarget(
            name: "PetsApp",
            dependencies: [
                .product(name: "RoutePresentation", package: "RoutePresentation")
            ]
        )
    ]
)
