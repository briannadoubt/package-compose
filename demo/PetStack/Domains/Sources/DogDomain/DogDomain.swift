import Foundation
import DogService
import Fetcher

@MainActor
public struct DogDomain {
    private let service: any DogServiceType
    private let fetcher: Fetcher

    public init(service: any DogServiceType = LiveDogService(), fetcher: Fetcher = Fetcher()) {
        self.service = service
        self.fetcher = fetcher
    }

    public func loadDog() async throws -> String {
        let serviceFact = try await service.fetchDogFact()
        let fetcherFact = try await fetcher.fetch(path: "/domains/dog")
        return "DogDomain => \(serviceFact) + \(fetcherFact)"
    }
}
