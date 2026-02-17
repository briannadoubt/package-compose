import Foundation

public struct ComposeResult: Sendable, Equatable {
    public let updatedCount: Int

    public init(updatedCount: Int) {
        self.updatedCount = updatedCount
    }
}

public enum PackageComposer {
    public static func applyVersionMap(
        composition: Composition,
        packageSwiftPath: String,
        environment: String? = nil
    ) throws -> ComposeResult {
        guard let packageContents = try? String(contentsOfFile: packageSwiftPath, encoding: .utf8) else {
            throw PackageComposeError.fileReadFailed(packageSwiftPath)
        }

        let rewritten = try rewrite(packageContents: packageContents, using: composition.dependencies(for: environment))

        do {
            try rewritten.contents.write(toFile: packageSwiftPath, atomically: true, encoding: .utf8)
        } catch {
            throw PackageComposeError.fileWriteFailed(packageSwiftPath)
        }

        return ComposeResult(updatedCount: rewritten.updatedCount)
    }

    static func rewrite(packageContents: String, using dependencies: [ComposedDependency]) throws -> (contents: String, updatedCount: Int) {
        var updatedContents = packageContents
        var updatedCount = 0

        for dependency in dependencies {
            let escapedURL = NSRegularExpression.escapedPattern(for: dependency.url)
            let pattern = #"\.package\s*\(\s*url\s*:\s*""# + escapedURL + #""\s*,\s*[^)]*\)"#
            let replacement = #".package(url: ""# + dependency.url + #"", "# + dependency.requirement.renderedClause + #")"#

            let regex = try NSRegularExpression(pattern: pattern)
            let nsRange = NSRange(updatedContents.startIndex..<updatedContents.endIndex, in: updatedContents)
            let matches = regex.numberOfMatches(in: updatedContents, range: nsRange)
            if matches > 0 {
                updatedCount += matches
                updatedContents = regex.stringByReplacingMatches(
                    in: updatedContents,
                    range: nsRange,
                    withTemplate: replacement
                )
            }
        }

        return (updatedContents, updatedCount)
    }
}
