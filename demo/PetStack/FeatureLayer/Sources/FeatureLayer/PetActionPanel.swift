import SwiftUI
import CatDomain
import DogDomain
import Components

@MainActor
public final class PetActionViewModel: ObservableObject {
    @Published public private(set) var catResult = ""
    @Published public private(set) var dogResult = ""

    private let catDomain: CatDomain
    private let dogDomain: DogDomain

    public init(catDomain: CatDomain = CatDomain(), dogDomain: DogDomain = DogDomain()) {
        self.catDomain = catDomain
        self.dogDomain = dogDomain
    }

    public func fetchCat() {
        Task {
            do {
                catResult = try await catDomain.loadCat()
            } catch {
                catResult = "Cat error: \(error.localizedDescription)"
            }
        }
    }

    public func fetchDog() {
        Task {
            do {
                dogResult = try await dogDomain.loadDog()
            } catch {
                dogResult = "Dog error: \(error.localizedDescription)"
            }
        }
    }
}

public struct PetActionPanel: View {
    @StateObject private var model: PetActionViewModel

    public init(model: PetActionViewModel = PetActionViewModel()) {
        _model = StateObject(wrappedValue: model)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("FeatureLayer Actions")
                .font(.title3.bold())

            HStack {
                Button("Load Cat") { model.fetchCat() }
                    .buttonStyle(PrimaryActionButtonStyle())

                Button("Load Dog") { model.fetchDog() }
                    .buttonStyle(PrimaryActionButtonStyle())
            }

            Text(model.catResult).font(.footnote)
            Text(model.dogResult).font(.footnote)
        }
        .padding(16)
    }
}
