import SwiftUI

/// A card's answer buttons (design decision 16): side by side when they fit,
/// and always stacked at accessibility text sizes, where three wrapped
/// buttons in a row are too narrow to read. With `oneLine`, side by side only
/// when each answer fits on one line at an equal width (the effort question's
/// Easy, Moderate, Hard).
struct ChoiceRow<Content: View>: View {
    var oneLine = false
    @ViewBuilder let content: Content

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        if typeSize.isAccessibilitySize {
            VStack(spacing: Theme.sm) { content }
        } else if oneLine {
            ViewThatFits(in: .horizontal) {
                EqualWidthRow(spacing: Theme.sm) { content }
                VStack(spacing: Theme.sm) { content }
            }
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Theme.sm) { content }
                VStack(spacing: Theme.sm) { content }
            }
        }
    }
}
