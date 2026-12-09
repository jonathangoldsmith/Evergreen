import SwiftUI

/// "Pick another time" on the Moved card, with its choices attached to the
/// button so the dialog presents from it. The card's VoiceOver action opens it
/// through the same binding.
struct PickAnotherTimeButton: View {
    let item: PlanItem
    @Binding var isPresented: Bool

    var body: some View {
        Button("Pick another time", action: open)
            .buttonStyle(GhostButtonStyle())
            .pickAnotherTime(for: item, isPresented: $isPresented)
    }

    private func open() {
        isPresented = true
    }
}

extension View {
    /// The change sheet for a workout: other times, and one optional question
    /// about whether the move is usual.
    func pickAnotherTime(for item: PlanItem, isPresented: Binding<Bool>) -> some View {
        sheet(isPresented: isPresented) { ChangeWorkoutSheet(item: item) }
    }
}
