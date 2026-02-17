import SwiftUI
import PetsFeature

public enum AppRoute: Hashable {
    case pets
}

public struct AppRouterView: View {
    @State private var route: AppRoute = .pets

    public init() {}

    public var body: some View {
        NavigationStack {
            switch route {
            case .pets:
                PetsFeatureView()
                    .navigationTitle("Pet Demo")
            }
        }
    }
}
