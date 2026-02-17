import SwiftUI

public struct PrimaryActionButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.headline)
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .foregroundStyle(.white)
            .background(configuration.isPressed ? Color.blue.opacity(0.7) : Color.blue)
            .clipShape(Capsule())
    }
}
