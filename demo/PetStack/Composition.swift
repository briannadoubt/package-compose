import Foundation

let composition = Composition(
    layers: [
        .layer(
            "core",
            dependencies: [
                .package(url: "https://example.local/core/network.git", from: "2.0.0"),
                .package(url: "https://example.local/core/components.git", from: "2.0.0"),
                .package(url: "https://github.com/apple/swift-log.git", from: "1.6.0")
            ]
        ),
        .layer(
            "services",
            extends: ["core"],
            dependencies: [
                .package(url: "https://example.local/services/cat-service.git", from: "3.0.0"),
                .package(url: "https://example.local/services/dog-service.git", from: "3.0.0")
            ]
        ),
        .layer(
            "domains",
            extends: ["services"],
            dependencies: [
                .package(url: "https://example.local/domains/cat-domain.git", from: "4.0.0"),
                .package(url: "https://example.local/domains/dog-domain.git", from: "4.0.0")
            ]
        ),
        .layer(
            "domainLayer",
            extends: ["domains"],
            dependencies: [
                .package(url: "https://example.local/domain-layer/domain-layer.git", from: "5.0.0")
            ]
        ),
        .layer(
            "features",
            extends: ["domainLayer"],
            dependencies: [
                .package(url: "https://example.local/features/pets.git", from: "6.0.0")
            ]
        ),
        .layer(
            "featureLayer",
            extends: ["features"],
            dependencies: [
                .package(url: "https://example.local/feature-layer/feature-layer.git", from: "7.0.0")
            ]
        ),
        .layer(
            "presentationLayer",
            extends: ["featureLayer"],
            dependencies: [
                .package(url: "https://example.local/presentation-layer/presentation-layer.git", from: "8.0.0")
            ]
        ),
        .layer(
            "app",
            extends: ["presentationLayer"],
            dependencies: [
                .package(url: "https://example.local/app/pets-app.git", from: "9.0.0")
            ]
        )
    ]
)
