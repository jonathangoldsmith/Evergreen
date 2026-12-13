import SwiftUI

/// The inside of a card that changes in place, such as a question and its
/// answer. The stack keeps the card around it the same view, so only the words
/// change and the card itself doesn't blink.
struct SwapContent<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            content.transition(Theme.Motion.swap)
        }
    }
}
