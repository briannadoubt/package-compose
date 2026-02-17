import Foundation
import PackageComposeCore

enum CLICommand {
    case help
    case initialize(path: String)
    case validate(compositionPath: String, layer: String?)
    case resolve(compositionPath: String, packagePath: String, environment: String?)
    case generatePackage(compositionPath: String, packageName: String, outputPath: String, packageType: String, environment: String?)
    case scaffoldPackage(compositionPath: String, packageName: String, rootPath: String, packageType: String, environment: String?, force: Bool)
    case generateXcodeProject(path: String, output: String?)

    static func parse(arguments: [String]) throws -> CLICommand {
        guard arguments.count > 1 else { return .help }
        let command = arguments[1]
        let flags = Array(arguments.dropFirst(2))

        switch command {
        case "help", "--help", "-h":
            return .help
        case "init":
            return .initialize(path: Self.value(for: "--path", in: flags) ?? "Composition.swift")
        case "validate":
            let selection = Self.value(for: "--layer", in: flags) ?? Self.value(for: "--environment", in: flags)
            return .validate(
                compositionPath: Self.value(for: "--composition", in: flags) ?? "Composition.swift",
                layer: selection
            )
        case "resolve":
            let selection = Self.value(for: "--layer", in: flags) ?? Self.value(for: "--environment", in: flags)
            return .resolve(
                compositionPath: Self.value(for: "--composition", in: flags) ?? "Composition.swift",
                packagePath: Self.value(for: "--package", in: flags) ?? "Package.swift",
                environment: selection
            )
        case "generate-package":
            guard let name = Self.value(for: "--name", in: flags), !name.isEmpty else {
                throw PackageComposeError.usage("Missing --name for generate-package.")
            }
            let selection = Self.value(for: "--layer", in: flags) ?? Self.value(for: "--environment", in: flags)
            return .generatePackage(
                compositionPath: Self.value(for: "--composition", in: flags) ?? "Composition.swift",
                packageName: name,
                outputPath: Self.value(for: "--output", in: flags) ?? "Package.generated.swift",
                packageType: Self.value(for: "--type", in: flags) ?? "executable",
                environment: selection
            )
        case "scaffold-package":
            guard let name = Self.value(for: "--name", in: flags), !name.isEmpty else {
                throw PackageComposeError.usage("Missing --name for scaffold-package.")
            }
            let selection = Self.value(for: "--layer", in: flags) ?? Self.value(for: "--environment", in: flags)
            return .scaffoldPackage(
                compositionPath: Self.value(for: "--composition", in: flags) ?? "Composition.swift",
                packageName: name,
                rootPath: Self.value(for: "--path", in: flags) ?? name,
                packageType: Self.value(for: "--type", in: flags) ?? "executable",
                environment: selection,
                force: Self.hasFlag("--force", in: flags)
            )
        case "generate-xcodeproj":
            return .generateXcodeProject(
                path: Self.value(for: "--path", in: flags) ?? ".",
                output: Self.value(for: "--output", in: flags)
            )
        default:
            throw PackageComposeError.usage("Unknown command '\(command)'. Run `package-compose help`.")
        }
    }

    func run() throws {
        switch self {
        case .help:
            print(Self.helpText)
        case let .initialize(path):
            try CompositionIO.writeSampleComposition(to: path)
            print("Created \(path)")
        case let .validate(compositionPath, layer):
            let composition = try CompositionIO.readComposition(at: compositionPath)
            let output = try CompositionValidator.validate(composition: composition, layer: layer)
            print(output)
        case let .resolve(compositionPath, packagePath, environment):
            let composition = try CompositionIO.readComposition(at: compositionPath)
            let result = try PackageComposer.applyVersionMap(
                composition: composition,
                packageSwiftPath: packagePath,
                environment: environment
            )
            print("Updated \(packagePath): \(result.updatedCount) dependency version(s) composed.")
        case let .generatePackage(compositionPath, packageName, outputPath, packageType, environment):
            let composition = try CompositionIO.readComposition(at: compositionPath)
            let kind = try GeneratedPackageKind(rawValue: packageType.normalizedTypeName())
                .unwrap(or: PackageComposeError.usage("Unsupported --type '\(packageType)'. Use executable or library."))
            let result = try PackageGenerator.generate(
                composition: composition,
                packageName: packageName,
                outputPath: outputPath,
                kind: kind,
                environment: environment
            )
            print(result.message)
        case let .scaffoldPackage(compositionPath, packageName, rootPath, packageType, environment, force):
            let composition = try CompositionIO.readComposition(at: compositionPath)
            let kind = try GeneratedPackageKind(rawValue: packageType.normalizedTypeName())
                .unwrap(or: PackageComposeError.usage("Unsupported --type '\(packageType)'. Use executable or library."))
            let result = try PackageScaffolder.scaffold(
                composition: composition,
                packageName: packageName,
                rootPath: rootPath,
                kind: kind,
                environment: environment,
                force: force
            )
            print(result.message)
        case let .generateXcodeProject(path, output):
            let result = try XcodeProjectGenerator.generate(packagePath: path, outputPath: output)
            print(result)
        }
    }

    private static func value(for flag: String, in flags: [String]) -> String? {
        guard let index = flags.firstIndex(of: flag), flags.indices.contains(index + 1) else { return nil }
        return flags[index + 1]
    }

    private static func hasFlag(_ flag: String, in flags: [String]) -> Bool {
        flags.contains(flag)
    }

    private static let helpText = """
    package-compose
    Compose Swift package dependency versions in one place.

    Commands:
      init [--path Composition.swift]
          Creates a starter composition file.

      validate [--composition Composition.swift] [--layer dev]
          Validates composition layering, inheritance, and conflicts without writing files.

      resolve [--composition Composition.swift] [--package Package.swift] [--layer dev]
          Applies composed versions to matching .package(url:..., ...) entries in Package.swift.

      generate-package --name MyPackage [--composition Composition.swift] [--output Package.generated.swift] [--type executable|library] [--layer dev]
          Generates a Package.swift-style manifest from Composition.swift.

      scaffold-package --name MyPackage [--composition Composition.swift] [--path ./MyPackage] [--type executable|library] [--layer dev] [--force]
          Generates a full Swift package scaffold (Package.swift, Sources, Tests).

      generate-xcodeproj [--path .] [--output ./package-compose.xcworkspace]
          Generates Xcode artifacts from the package manifest.
          Uses `swift package generate-xcodeproj` when available and falls back to creating an .xcworkspace.
    """
}

private extension String {
    func normalizedTypeName() -> String {
        trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }
}

private extension Optional {
    func unwrap(or error: @autoclosure () -> Error) throws -> Wrapped {
        switch self {
        case let .some(value):
            return value
        case .none:
            throw error()
        }
    }
}
