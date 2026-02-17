import Foundation

public enum CompositionValidator {
    public static func validate(composition: Composition, layer: String?) throws -> String {
        if composition.layers.isEmpty {
            let deps = try composition.dependencies(for: layer)
            let lines = deps.map { "- \($0.url) (\($0.requirement.renderedClause))" }
            return """
            Validation OK
            Mode: flat dependencies
            Resolved dependencies: \(deps.count)
            \(lines.joined(separator: "\n"))
            """
        }

        let resolvedLayer = try selectedLayer(in: composition, requestedLayer: layer)
        let report = try composition.resolutionReport(for: resolvedLayer)

        let lines = report.dependencies.map { "- \($0.url) (\($0.requirement.renderedClause))" }
        return """
        Validation OK
        Selected layer: \(report.layer)
        Layer order: \(report.orderedLayers.joined(separator: " -> "))
        Resolved dependencies: \(report.dependencies.count)
        \(lines.joined(separator: "\n"))
        """
    }

    private static func selectedLayer(in composition: Composition, requestedLayer: String?) throws -> String {
        if let requestedLayer {
            return requestedLayer
        }

        let parentNames = Set(composition.layers.flatMap(\.extends))
        let leafLayers = composition.layers.map(\.name).filter { !parentNames.contains($0) }
        if leafLayers.count == 1, let single = leafLayers.first {
            return single
        }

        throw PackageComposeError.usage("Composition defines multiple layers. Pass --layer <name>.")
    }
}
