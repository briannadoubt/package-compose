import Foundation
import CatService
import Fetcher

@MainActor
public struct CatDomain {
    private let service: any CatServiceType
    private let fetcher: Fetcher

    public init(service: any CatServiceType = LiveCatService(), fetcher: Fetcher = Fetcher()) {
        self.service = service
        self.fetcher = fetcher
    }

    public func loadCat() async throws -> String {
        let serviceFact = try await service.fetchCatFact()
        let fetcherFact = try await fetcher.fetch(path: "/domains/cat")
        return "CatDomain => \(serviceFact) + \(fetcherFact)"
    }
}
