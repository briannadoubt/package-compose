import Foundation
import PackageComposeCore

enum CLICommand {
    case help
    case initialize(path: String)
    case validate(compositionPath: String, layer: String?)
    case planUpgrade(compositionPath: String, fromLayer: String, toLayer: String, bump: String, format: String)
    case openUpgradePRs(
        compositionPath: String,
        fromLayer: String,
        toLayer: String,
        bump: String,
        yes: Bool,
        dryRun: Bool,
        base: String,
        headPrefix: String?,
        titlePrefix: String?
    )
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
        case "plan-upgrade":
            guard let fromLayer = Self.value(for: "--from", in: flags), !fromLayer.isEmpty else {
                throw PackageComposeError.usage("Missing --from for plan-upgrade.")
            }
            guard let toLayer = Self.value(for: "--to", in: flags), !toLayer.isEmpty else {
                throw PackageComposeError.usage("Missing --to for plan-upgrade.")
            }
            return .planUpgrade(
                compositionPath: Self.value(for: "--composition", in: flags) ?? "Composition.swift",
                fromLayer: fromLayer,
                toLayer: toLayer,
                bump: Self.value(for: "--bump", in: flags) ?? "major",
                format: Self.value(for: "--format", in: flags) ?? "text"
            )
        case "open-upgrade-prs":
            guard let fromLayer = Self.value(for: "--from", in: flags), !fromLayer.isEmpty else {
                throw PackageComposeError.usage("Missing --from for open-upgrade-prs.")
            }
            guard let toLayer = Self.value(for: "--to", in: flags), !toLayer.isEmpty else {
                throw PackageComposeError.usage("Missing --to for open-upgrade-prs.")
            }
            return .openUpgradePRs(
                compositionPath: Self.value(for: "--composition", in: flags) ?? "Composition.swift",
                fromLayer: fromLayer,
                toLayer: toLayer,
                bump: Self.value(for: "--bump", in: flags) ?? "major",
                yes: Self.hasFlag("--yes", in: flags),
                dryRun: Self.hasFlag("--dry-run", in: flags),
                base: Self.value(for: "--base", in: flags) ?? "main",
                headPrefix: Self.value(for: "--head-prefix", in: flags),
                titlePrefix: Self.value(for: "--title-prefix", in: flags)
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
        case let .planUpgrade(compositionPath, fromLayer, toLayer, bump, format):
            let composition = try CompositionIO.readComposition(at: compositionPath)
            let bumpType = try VersionBump(rawValue: bump.normalizedTypeName())
                .unwrap(or: PackageComposeError.usage("Unsupported --bump '\(bump)'. Use major, minor, or patch."))
            let outputFormat = try UpgradePlanOutputFormat(rawValue: format.normalizedTypeName())
                .unwrap(or: PackageComposeError.usage("Unsupported --format '\(format)'. Use text or json."))
            let plan = try UpgradePlanner.plan(
                composition: composition,
                from: fromLayer,
                to: toLayer,
                bump: bumpType
            )
            print(try plan.rendered(format: outputFormat))
        case let .openUpgradePRs(compositionPath, fromLayer, toLayer, bump, yes, dryRun, base, headPrefix, titlePrefix):
            let composition = try CompositionIO.readComposition(at: compositionPath)
            let bumpType = try VersionBump(rawValue: bump.normalizedTypeName())
                .unwrap(or: PackageComposeError.usage("Unsupported --bump '\(bump)'. Use major, minor, or patch."))
            let plan = try UpgradePlanner.plan(
                composition: composition,
                from: fromLayer,
                to: toLayer,
                bump: bumpType
            )
            let options = UpgradePRAssistantOptions(
                autoApprove: yes,
                dryRun: dryRun,
                baseBranch: base,
                headPrefix: headPrefix,
                titlePrefix: titlePrefix
            )
            try UpgradePRAssistant().run(plan: plan, options: options)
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

      plan-upgrade --from core --to app [--bump major] [--format text|json] [--composition Composition.swift]
          Produces ordered PR/release waves for a deep transitive upgrade.

      open-upgrade-prs --from core --to app [--bump major] [--composition Composition.swift] [--yes] [--dry-run] [--base main] [--head-prefix upgrade/core-major] [--title-prefix \"[MAJOR] core wave\"]
          Interactive assistant to open draft PRs wave-by-wave via GitHub CLI.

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
