import Foundation

public enum CompositionIO {
    private static let packagePattern = #"\.package\s*\(\s*url\s*:\s*"([^"]+)"\s*,\s*(from|exact|branch|revision|upToNextMajor|upToNextMinor)\s*:\s*"([^"]+)"(?:\s*,\s*in\s*:\s*\[([^\]]*)\])?\s*\)"#
    private static let layerPattern = #"\.layer\s*\(\s*"([^"]+)"\s*(?:,\s*extends\s*:\s*\[([^\]]*)\])?\s*,\s*dependencies\s*:\s*\[(.*?)\]\s*\)"#
    private static let environmentPattern = #""([^"]+)""#

    public static func readComposition(at path: String) throws -> Composition {
        guard let contents = try? String(contentsOfFile: path, encoding: .utf8) else {
            throw PackageComposeError.fileReadFailed(path)
        }

        let layerRegex = try NSRegularExpression(pattern: layerPattern, options: [.dotMatchesLineSeparators])
        let nsContents = contents as NSString
        let layerMatches = layerRegex.matches(in: contents, range: NSRange(location: 0, length: nsContents.length))

        let layers: [CompositionLayer] = try layerMatches.map { match in
            guard match.numberOfRanges == 4 else {
                throw PackageComposeError.invalidComposition("Failed to parse layer declaration.")
            }

            let name = nsContents.substring(with: match.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines)
            let extendsRaw = match.range(at: 2).location == NSNotFound ? "" : nsContents.substring(with: match.range(at: 2))
            let dependenciesRaw = nsContents.substring(with: match.range(at: 3))
            let extends = parseEnvironments(from: extendsRaw).sorted()
            let dependencies = try parseDependencies(from: dependenciesRaw)
            return CompositionLayer(name: name, extends: extends, dependencies: dependencies)
        }

        let stripped = layerRegex.stringByReplacingMatches(
            in: contents,
            range: NSRange(location: 0, length: nsContents.length),
            withTemplate: ""
        )
        let dependencies = try parseDependencies(from: stripped)

        if layers.isEmpty && dependencies.isEmpty {
            throw PackageComposeError.invalidComposition(
                "No dependencies found. Define `.package(...)` or `.layer(..., dependencies: [...])`."
            )
        }

        return Composition(layers: layers, dependencies: dependencies)
    }

    public static func writeSampleComposition(to path: String) throws {
        let sample = """
        import Foundation

        let composition = Composition(
            layers: [
                .layer(
                    "base",
                    dependencies: [
                        .package(url: "https://github.com/Alamofire/Alamofire.git", from: "5.10.2")
                    ]
                ),
                .layer(
                    "ios",
                    extends: ["base"],
                    dependencies: [
                        .package(url: "https://github.com/apple/swift-log.git", from: "1.6.0")
                    ]
                ),
                .layer(
                    "dev",
                    extends: ["ios"],
                    dependencies: [
                        .package(url: "https://github.com/pointfreeco/swift-snapshot-testing.git", exact: "1.16.0")
                    ]
                )
            ]
        )
        """

        do {
            try sample.write(toFile: path, atomically: true, encoding: .utf8)
        } catch {
            throw PackageComposeError.fileWriteFailed(path)
        }
    }

    private static func parseEnvironments(from text: String) -> Set<String> {
        guard !text.isEmpty else { return [] }

        let regex = try? NSRegularExpression(pattern: environmentPattern)
        let nsText = text as NSString
        let matches = regex?.matches(in: text, range: NSRange(location: 0, length: nsText.length)) ?? []

        let values = matches.map { nsText.substring(with: $0.range(at: 1)).trimmingCharacters(in: .whitespacesAndNewlines) }
        return Set(values.filter { !$0.isEmpty })
    }

    private static func parseDependencies(from text: String) throws -> [ComposedDependency] {
        let regex = try NSRegularExpression(pattern: packagePattern)
        let nsText = text as NSString
        let matches = regex.matches(in: text, range: NSRange(location: 0, length: nsText.length))

        return try matches.map { match in
            guard match.numberOfRanges == 5 else {
                throw PackageComposeError.invalidComposition("Failed to parse dependency declaration.")
            }

            let url = nsText.substring(with: match.range(at: 1))
            let requirementLabel = nsText.substring(with: match.range(at: 2))
            let requirementVersion = nsText.substring(with: match.range(at: 3))
            let environmentList = match.range(at: 4).location == NSNotFound ? "" : nsText.substring(with: match.range(at: 4))
            let environments = parseEnvironments(from: environmentList)

            guard let requirement = VersionRequirement.parse(label: requirementLabel, version: requirementVersion) else {
                throw PackageComposeError.invalidComposition("Unsupported requirement '\(requirementLabel)'.")
            }

            return ComposedDependency(url: url, requirement: requirement, environments: environments)
        }
    }
}
