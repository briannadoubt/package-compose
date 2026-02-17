import Foundation
import Network

public protocol DogServiceType: Sendable {
    func fetchDogFact() async throws -> String
}

public struct LiveDogService: DogServiceType {
    private let networkClient: any NetworkClient

    public init(networkClient: any NetworkClient = ShimNetworkClient()) {
        self.networkClient = networkClient
    }

    public func fetchDogFact() async throws -> String {
        try await networkClient.request("/services/dog")
    }
}
