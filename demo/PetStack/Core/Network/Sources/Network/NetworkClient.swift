import Foundation

public protocol NetworkClient: Sendable {
    func request(_ path: String) async throws -> String
}

public struct ShimNetworkClient: NetworkClient {
    public init() {}

    public func request(_ path: String) async throws -> String {
        "Network shim response for \(path)"
    }
}
