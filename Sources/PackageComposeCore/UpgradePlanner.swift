import Foundation

public enum VersionBump: String, Sendable {
    case major
    case minor
    case patch
}

public enum UpgradePlanOutputFormat: String, Sendable {
    case text
    case json
}

public struct UpgradeLayerStep: Sendable, Equatable {
    public let layer: String
    public let repositories: [ComposedDependency]

    public init(layer: String, repositories: [ComposedDependency]) {
        self.layer = layer
        self.repositories = repositories
    }
}

public struct UpgradePlan: Sendable, Equatable {
    public let fromLayer: String
    public let toLayer: String
    public let bump: VersionBump
    public let orderedLayers: [UpgradeLayerStep]

    public init(fromLayer: String, toLayer: String, bump: VersionBump, orderedLayers: [UpgradeLayerStep]) {
        self.fromLayer = fromLayer
        self.toLayer = toLayer
        self.bump = bump
        self.orderedLayers = orderedLayers
    }

    public var repositoryCount: Int {
        Set(orderedLayers.flatMap { $0.repositories.map(\.url) }).count
    }

    public var rendered: String {
        var lines: [String] = []
        lines.append("Upgrade Plan")
        lines.append("From layer: \(fromLayer)")
        lines.append("To layer: \(toLayer)")
        lines.append("Bump type: \(bump.rawValue)")
        lines.append("Affected layers: \(orderedLayers.count)")
        lines.append("Unique repositories: \(repositoryCount)")
        lines.append("")

        for (index, step) in orderedLayers.enumerated() {
            lines.append("Wave \(index + 1): \(step.layer)")
            if step.repositories.isEmpty {
                lines.append("  - No direct repositories declared in this layer")
                continue
            }
            for repository in step.repositories.sorted(by: { $0.url < $1.url }) {
                lines.append("  - \(repository.url) (\(repository.requirement.renderedClause))")
            }
        }

        return lines.joined(separator: "\n")
    }

    public func rendered(format: UpgradePlanOutputFormat) throws -> String {
        switch format {
        case .text:
            return rendered
        case .json:
            return try renderedJSON()
        }
    }

    private func renderedJSON() throws -> String {
        let jsonObject: [String: Any] = [
            "fromLayer": fromLayer,
            "toLayer": toLayer,
            "bump": bump.rawValue,
            "affectedLayerCount": orderedLayers.count,
            "repositoryCount": repositoryCount,
            "waves": orderedLayers.enumerated().map { index, step in
                [
                    "number": index + 1,
                    "layer": step.layer,
                    "repositories": step.repositories
                        .sorted(by: { $0.url < $1.url })
                        .map {
                            [
                                "url": $0.url,
                                "requirement": $0.requirement.renderedClause
                            ]
                        }
                ]
            }
        ]

        let data = try JSONSerialization.data(withJSONObject: jsonObject, options: [.prettyPrinted, .sortedKeys])
        guard let output = String(data: data, encoding: .utf8) else {
            throw PackageComposeError.commandFailed("Failed to encode upgrade plan JSON.")
        }
        return output
    }
}

public enum UpgradePlanner {
    public static func plan(
        composition: Composition,
        from fromLayer: String,
        to toLayer: String,
        bump: VersionBump
    ) throws -> UpgradePlan {
        guard !composition.layers.isEmpty else {
            throw PackageComposeError.usage("Upgrade planning requires layered composition.")
        }

        let report = try composition.resolutionReport(for: toLayer)
        guard let startIndex = report.orderedLayers.firstIndex(of: fromLayer) else {
            throw PackageComposeError.usage("Layer '\(fromLayer)' is not in the dependency path to '\(toLayer)'.")
        }

        let layerMap = Dictionary(uniqueKeysWithValues: composition.layers.map { ($0.name, $0) })
        let relevantLayers = Array(report.orderedLayers[startIndex...])
        let steps = relevantLayers.map { layerName -> UpgradeLayerStep in
            let repositories = layerMap[layerName]?.dependencies ?? []
            return UpgradeLayerStep(layer: layerName, repositories: repositories)
        }

        return UpgradePlan(
            fromLayer: fromLayer,
            toLayer: toLayer,
            bump: bump,
            orderedLayers: steps
        )
    }
}
