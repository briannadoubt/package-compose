import Foundation

public enum GeneratedPackageKind: String, Sendable {
    case executable
    case library
}

public enum PackageManifestRenderer {
    public static func render(
        packageName: String,
        dependencies: [ComposedDependency],
        kind: GeneratedPackageKind
    ) -> String {
        let targetName = PackageNaming.targetName(from: packageName)
        let dependencyLines = dependencies
            .map { #"        .package(url: "\#($0.url)", \#($0.requirement.renderedClause))"# }
            .joined(separator: ",\n")

        let targetLines: [String]
        switch kind {
        case .executable:
            targetLines = [
                #"        .executableTarget("#,
                #"            name: "\#(targetName)","#,
                #"            dependencies: []"#,
                "        )"
            ]
        case .library:
            targetLines = [
                #"        .target("#,
                #"            name: "\#(targetName)","#,
                #"            dependencies: []"#,
                "        )"
            ]
        }

        return """
        // swift-tools-version: 6.2
        import PackageDescription

        let package = Package(
            name: "\(packageName)",
            products: [
                \(renderedProducts(packageName: packageName, targetName: targetName, kind: kind))
            ],
            dependencies: [
        \(dependencyLines)
            ],
            targets: [
        \(targetLines.joined(separator: "\n"))
            ]
        )
        """
    }

    private static func renderedProducts(packageName: String, targetName: String, kind: GeneratedPackageKind) -> String {
        switch kind {
        case .executable:
            return #".executable(name: "\#(packageName)", targets: ["\#(targetName)"])"#
        case .library:
            return #".library(name: "\#(packageName)", targets: ["\#(targetName)"])"#
        }
    }
}
