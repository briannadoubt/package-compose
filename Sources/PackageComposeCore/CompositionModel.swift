import Foundation

public struct Composition: Sendable {
    public let layers: [CompositionLayer]
    public let dependencies: [ComposedDependency]

    public init(layers: [CompositionLayer] = [], dependencies: [ComposedDependency] = []) {
        self.layers = layers
        self.dependencies = dependencies
    }

    public func dependencies(for environment: String?) throws -> [ComposedDependency] {
        guard let environment else {
            if !layers.isEmpty {
                let parentNames = Set(layers.flatMap(\.extends))
                let leafLayers = layers.map(\.name).filter { !parentNames.contains($0) }
                if leafLayers.count == 1, let single = leafLayers.first {
                    return try dependencies(forLayer: single)
                }
                throw PackageComposeError.usage("Composition defines multiple layers. Pass --layer <name>.")
            }
            return dependencies.filter { $0.environments.isEmpty }
        }

        if layers.contains(where: { $0.name == environment }) {
            return try dependencies(forLayer: environment)
        }

        return dependencies.filter { dependency in
            dependency.environments.isEmpty || dependency.environments.contains(environment)
        }
    }

    public func dependencies(forLayer layerName: String) throws -> [ComposedDependency] {
        try resolveLayer(layerName).dependencies
    }

    public func resolutionReport(for layerName: String) throws -> CompositionResolutionReport {
        let resolution = try resolveLayer(layerName)
        return CompositionResolutionReport(
            layer: layerName,
            orderedLayers: resolution.orderedLayers,
            dependencies: resolution.dependencies
        )
    }

    private func resolveLayer(_ layerName: String) throws -> (orderedLayers: [String], dependencies: [ComposedDependency]) {
        let layerMap = Dictionary(uniqueKeysWithValues: layers.map { ($0.name, $0) })
        guard layerMap[layerName] != nil else {
            throw PackageComposeError.invalidComposition("Unknown layer '\(layerName)'.")
        }

        var visiting = Set<String>()
        var visited = Set<String>()
        var orderedLayers: [String] = []

        func visit(_ name: String) throws {
            if visited.contains(name) { return }
            if visiting.contains(name) {
                throw PackageComposeError.invalidComposition("Cycle detected in layer inheritance at '\(name)'.")
            }

            guard let layer = layerMap[name] else {
                throw PackageComposeError.invalidComposition("Layer '\(name)' extends missing layer.")
            }

            visiting.insert(name)
            for parent in layer.extends {
                try visit(parent)
            }
            visiting.remove(name)
            visited.insert(name)
            orderedLayers.append(layer.name)
        }

        try visit(layerName)

        let selectedLayerURLs = Set(layerMap[layerName]?.dependencies.map(\.url) ?? [])
        var byURL: [String: [(layer: String, dependency: ComposedDependency)]] = [:]

        for layerName in orderedLayers {
            guard let layer = layerMap[layerName] else { continue }
            for dependency in layer.dependencies {
                byURL[dependency.url, default: []].append((layerName, dependency))
            }
        }

        var effective: [ComposedDependency] = []
        var conflicts: [String] = []

        for (url, entries) in byURL {
            let uniqueRequirements = Set(entries.map { $0.dependency.requirement })
            if uniqueRequirements.count > 1, !selectedLayerURLs.contains(url) {
                let detail = entries
                    .map { "\($0.layer)=\($0.dependency.requirement.renderedClause)" }
                    .joined(separator: ", ")
                conflicts.append("\(url) -> [\(detail)]")
            }

            if let winner = entries.last?.dependency {
                effective.append(winner)
            }
        }

        if !conflicts.isEmpty {
            throw PackageComposeError.dependencyConflict(
                "Layer '\(layerName)' inherits conflicting requirements. Add an explicit override in '\(layerName)'. Conflicts: \(conflicts.joined(separator: "; "))"
            )
        }

        return (orderedLayers, effective.sorted(by: { $0.url < $1.url }))
    }
}

public struct CompositionResolutionReport: Sendable, Equatable {
    public let layer: String
    public let orderedLayers: [String]
    public let dependencies: [ComposedDependency]

    public init(layer: String, orderedLayers: [String], dependencies: [ComposedDependency]) {
        self.layer = layer
        self.orderedLayers = orderedLayers
        self.dependencies = dependencies
    }
}

public struct CompositionLayer: Sendable, Equatable {
    public let name: String
    public let extends: [String]
    public let dependencies: [ComposedDependency]

    public init(name: String, extends: [String] = [], dependencies: [ComposedDependency]) {
        self.name = name
        self.extends = extends
        self.dependencies = dependencies
    }
}

public struct ComposedDependency: Sendable, Equatable, Hashable {
    public let url: String
    public let requirement: VersionRequirement
    public let environments: Set<String>

    public init(url: String, requirement: VersionRequirement, environments: Set<String> = []) {
        self.url = url
        self.requirement = requirement
        self.environments = environments
    }
}

public enum VersionRequirement: Sendable, Equatable, Hashable {
    case from(String)
    case exact(String)
    case branch(String)
    case revision(String)
    case upToNextMajor(String)
    case upToNextMinor(String)

    static let supportedLabels: Set<String> = [
        "from", "exact", "branch", "revision", "upToNextMajor", "upToNextMinor"
    ]

    static func parse(label: String, version: String) -> VersionRequirement? {
        switch label {
        case "from":
            return .from(version)
        case "exact":
            return .exact(version)
        case "branch":
            return .branch(version)
        case "revision":
            return .revision(version)
        case "upToNextMajor":
            return .upToNextMajor(version)
        case "upToNextMinor":
            return .upToNextMinor(version)
        default:
            return nil
        }
    }

    public var renderedClause: String {
        switch self {
        case let .from(value):
            return #"from: "\#(value)""#
        case let .exact(value):
            return #"exact: "\#(value)""#
        case let .branch(value):
            return #"branch: "\#(value)""#
        case let .revision(value):
            return #"revision: "\#(value)""#
        case let .upToNextMajor(value):
            return #"upToNextMajor: "\#(value)""#
        case let .upToNextMinor(value):
            return #"upToNextMinor: "\#(value)""#
        }
    }
}
