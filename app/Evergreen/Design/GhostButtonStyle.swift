import SwiftUI

/// Ghost button: 1px rule border, at least 44pt tall.
struct GhostButtonStyle: ButtonStyle {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.medium))
            .foregroundStyle(Theme.text)
            // Wraps at large text sizes instead of widening the page.
            // ViewThatFits still measures the one-line width to pick a row or a stack.
            .multilineTextAlignment(.center)
            .frame(maxWidth: .infinity, minHeight: 44)
            .padding(.horizontal, Theme.md)
            .background {
                RoundedRectangle(cornerRadius: Theme.radiusButton)
                    .strokeBorder(Theme.rule, lineWidth: 1)
            }
            .contentShape(.rect(cornerRadius: Theme.radiusButton))
            .opacity(configuration.isPressed ? 0.6 : 1)
            .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
            .animation(Theme.Motion.press, value: configuration.isPressed)
    }
}
