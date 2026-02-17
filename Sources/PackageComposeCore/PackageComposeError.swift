import Foundation

public enum PackageComposeError: LocalizedError {
    case usage(String)
    case fileReadFailed(String)
    case fileWriteFailed(String)
    case invalidComposition(String)
    case dependencyConflict(String)
    case commandFailed(String)

    public var errorDescription: String? {
        switch self {
        case let .usage(message):
            return message
        case let .fileReadFailed(path):
            return "Failed to read file at \(path)."
        case let .fileWriteFailed(path):
            return "Failed to write file at \(path)."
        case let .invalidComposition(reason):
            return "Invalid Composition.swift: \(reason)"
        case let .dependencyConflict(reason):
            return "Dependency conflict: \(reason)"
        case let .commandFailed(reason):
            return reason
        }
    }
}
