import SwiftUI

/// Transparent hit target for the button painted by Metal.
struct SpinButton: View {
    @Binding var isPressed: Bool
    let action: () -> Void

    var body: some View {
        Button("Spin", action: action)
            .buttonStyle(PlungerStyle(isPressed: $isPressed))
            .accessibilityLabel("Spin")
    }

    private struct PlungerStyle: ButtonStyle {
        @Binding var isPressed: Bool

        func makeBody(configuration: Configuration) -> some View {
            Color.clear
                .contentShape(.rect.inset(by: -12))
                .onChange(of: configuration.isPressed) { isPressed = configuration.isPressed }
        }
    }
}
