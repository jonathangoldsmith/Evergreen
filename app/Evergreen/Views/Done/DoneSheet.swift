import SwiftUI

/// Shown when a workout finishes a plan item (range plan item 14): the points,
/// counted up, the 2× badge for a comeback, the week, and the pine buddy
/// celebrating with a tier filled. No confetti (DESIGN.md).
struct DoneSheet: View {
    let completion: Completion

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown = 0.0

    /// The system's sheet takes about this long to come up, and doesn't say when
    /// it has. The count and the buddy wait for it.
    static let rise = 0.5

    var body: some View {
        // Centered when it fits; scrolls when large text makes it taller than the sheet.
        ViewThatFits(in: .vertical) {
            content
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            ScrollView {
                content
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, Theme.lg)
            }
        }
        .padding(.horizontal, Theme.lg)
        .safeAreaInset(edge: .bottom) {
            Button("Nice") { dismiss() }
                .buttonStyle(PrimaryButtonStyle())
                .padding(Theme.lg)
        }
        .background(Theme.surface)
        .task { await countUp() }
    }

    private var content: some View {
        VStack(spacing: Theme.xl) {
            DoneSummary(completion: completion, shown: shown)
            EffortQuestion(completion: completion)
        }
    }

    /// 600 ms ease-out count-up; none under Reduce Motion (DESIGN.md Motion).
    private func countUp() async {
        let target = Double(completion.points)
        guard !reduceMotion else {
            shown = target
            return
        }
        // Dropped as the sheet comes up: the next go does the counting.
        do { try await Task.sleep(for: .seconds(Self.rise)) } catch { return }
        withAnimation(Theme.Motion.enter(Theme.Motion.long)) { shown = target }
    }
}
