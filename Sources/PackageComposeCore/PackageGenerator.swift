import Foundation

public struct PackageGenerationResult: Sendable, Equatable {
    public let outputPath: String
    public let message: String

    public init(outputPath: String, message: String) {
        self.outputPath = outputPath
        self.message = message
    }
}

public enum PackageGenerator {
    public static func generate(
        composition: Composition,
        packageName: String,
        outputPath: String,
        kind: GeneratedPackageKind,
        environment: String? = nil
    ) throws -> PackageGenerationResult {
        let selectedDependencies = try composition.dependencies(for: environment)
        let manifest = PackageManifestRenderer.render(
            packageName: packageName,
            dependencies: selectedDependencies,
            kind: kind
        )

        do {
            try manifest.write(toFile: outputPath, atomically: true, encoding: .utf8)
        } catch {
            throw PackageComposeError.fileWriteFailed(outputPath)
        }

        return PackageGenerationResult(
            outputPath: outputPath,
            message: "Generated \(outputPath) with \(selectedDependencies.count) dependency declaration(s)."
        )
    }
}
