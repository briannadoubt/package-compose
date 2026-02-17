import Foundation

public struct PackageScaffoldResult: Sendable, Equatable {
    public let rootPath: String
    public let message: String

    public init(rootPath: String, message: String) {
        self.rootPath = rootPath
        self.message = message
    }
}

public enum PackageScaffolder {
    public static func scaffold(
        composition: Composition,
        packageName: String,
        rootPath: String,
        kind: GeneratedPackageKind,
        environment: String? = nil,
        force: Bool = false
    ) throws -> PackageScaffoldResult {
        let rootURL = URL(fileURLWithPath: rootPath)
        let fileManager = FileManager.default

        if fileManager.fileExists(atPath: rootURL.path), !force {
            throw PackageComposeError.usage("Path \(rootURL.path) already exists. Use --force to overwrite files.")
        }

        try fileManager.createDirectory(at: rootURL, withIntermediateDirectories: true)

        let dependencies = try composition.dependencies(for: environment)
        let manifest = PackageManifestRenderer.render(
            packageName: packageName,
            dependencies: dependencies,
            kind: kind
        )

        let targetName = PackageNaming.targetName(from: packageName)
        let packagePath = rootURL.appendingPathComponent("Package.swift")
        let sourceDir = rootURL.appendingPathComponent("Sources").appendingPathComponent(targetName)
        let testsDir = rootURL.appendingPathComponent("Tests").appendingPathComponent("\(targetName)Tests")
        let sourceFile = sourceDir.appendingPathComponent(kind == .executable ? "main.swift" : "\(targetName).swift")
        let testFile = testsDir.appendingPathComponent("\(targetName)Tests.swift")

        try fileManager.createDirectory(at: sourceDir, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: testsDir, withIntermediateDirectories: true)

        try write(text: manifest, to: packagePath.path)
        try write(text: starterSource(targetName: targetName, kind: kind), to: sourceFile.path)
        try write(text: starterTest(targetName: targetName), to: testFile.path)

        return PackageScaffoldResult(
            rootPath: rootURL.path,
            message: "Scaffolded package at \(rootURL.path) with dependencies for \(environment ?? "default")."
        )
    }

    private static func write(text: String, to path: String) throws {
        do {
            try text.write(toFile: path, atomically: true, encoding: .utf8)
        } catch {
            throw PackageComposeError.fileWriteFailed(path)
        }
    }

    private static func starterSource(targetName: String, kind: GeneratedPackageKind) -> String {
        switch kind {
        case .executable:
            let typeName = PackageNaming.typeName(from: targetName)
            return """
            import Foundation

            @main
            struct \(typeName)Main {
                static func main() {
                    print("Hello from \(targetName)")
                }
            }
            """
        case .library:
            return """
            import Foundation

            public enum \(PackageNaming.typeName(from: targetName)) {
                public static let version = "0.1.0"
            }
            """
        }
    }

    private static func starterTest(targetName: String) -> String {
        """
        import XCTest
        @testable import \(targetName)

        final class \(targetName)Tests: XCTestCase {
            func testExample() {
                XCTAssertTrue(true)
            }
        }
        """
    }
}
