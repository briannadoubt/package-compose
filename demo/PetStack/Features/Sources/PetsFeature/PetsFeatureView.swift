import SwiftUI
import FeatureLayer

public struct PetsFeatureView: View {
    public init() {}

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Pets Feature")
                .font(.largeTitle.bold())
            PetActionPanel()
        }
        .padding(20)
    }
}
