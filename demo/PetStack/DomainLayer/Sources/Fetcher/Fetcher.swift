import Foundation
import Network

public actor Fetcher {
    private let networkClient: any NetworkClient

    public init(networkClient: any NetworkClient = ShimNetworkClient()) {
        self.networkClient = networkClient
    }

    public func fetch(path: String) async throws -> String {
        try await networkClient.request(path)
    }
}
