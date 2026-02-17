import Foundation
import Network

public protocol CatServiceType: Sendable {
    func fetchCatFact() async throws -> String
}

public struct LiveCatService: CatServiceType {
    private let networkClient: any NetworkClient

    public init(networkClient: any NetworkClient = ShimNetworkClient()) {
        self.networkClient = networkClient
    }

    public func fetchCatFact() async throws -> String {
        try await networkClient.request("/services/cat")
    }
}
