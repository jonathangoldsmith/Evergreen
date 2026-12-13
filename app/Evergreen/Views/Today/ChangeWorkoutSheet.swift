import SwiftUI

/// Changing a planned workout (learning loop plan, D7): other times as flat
/// rows, then one optional question in the same sheet, "usually, or just this
/// once?". A workout Evergreen moved from what it learned can be put back, or
/// the learning stopped, here (D9, D11). Nothing in the sheet uses the accent:
/// these are the person's choices, not the agent's.
struct ChangeWorkoutSheet: View {
    let item: PlanItem

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var phase = Phase.choosing
    @State private var stopFailed = false

    enum Phase: Equatable {
        case choosing
        case asking(UsualQuestion)
        case saving(UsualQuestion)
        case failed(UsualQuestion)
        case confirmed(UsualQuestion)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(Theme.text)
                    .accessibilityAddTraits(.isHeader)
                    .padding(.bottom, model.intensity(for: item) == nil ? Theme.md : Theme.xs)
                if let intensity = model.intensity(for: item) {
                    Text(intensity.sentence(activityType: item.slot.activityType))
                        .font(.footnote)
                        .foregroundStyle(Theme.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.bottom, Theme.md)
                }
                content.transition(Theme.Motion.swap)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Theme.md)
            .padding(.vertical, Theme.lg)
        }
        .background(Theme.surface)
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder
    private var content: some View {
        switch phase {
        case .choosing:
            choices
        case .asking(let question), .saving(let question):
            ask(question, saving: phase == .saving(question))
        case .failed(let question):
            note("Couldn’t save that.")
            buttons {
                Button("Try again") { answer(question) }
                Button("Just this once") { dismiss() }
            }
        case .confirmed(let question):
            note(question.confirmation)
            buttons {
                Button("Done") { dismiss() }
            }
        }
    }

    // MARK: Choosing

    @ViewBuilder
    private var choices: some View {
        label("Another time")
        Rectangle().fill(Theme.rule).frame(height: 1)
        ForEach(alternatives, id: \.self) { start in
            row(Self.label(for: start, now: model.now)) { pick(start) }
        }
        if let before = model.learnedMove(for: item)?.before {
            label("Evergreen moved this one")
                .padding(.top, Theme.lg)
            Rectangle().fill(Theme.rule).frame(height: 1)
            row("Put it back to \(before.start.clock)") {
                model.putBack(item)
                dismiss()
            }
            row("Stop moving \(weekday)s to \(item.slot.start.clock)",
                note: stopFailed ? "Couldn’t do that. Try again." : "Forgets what you said about \(before.start.clock).") {
                Task {
                    if await model.stopUsual(behind: item) { dismiss() } else { stopFailed = true }
                }
            }
        }
    }

    private func pick(_ start: Date) {
        let question = UsualQuestion(item: item, movedTo: start, calendar: model.calendar)
        model.move(item, to: start)
        if let question {
            phase = .asking(question)
        } else {
            dismiss()
        }
    }

    // MARK: The question

    @ViewBuilder
    private func ask(_ question: UsualQuestion, saving: Bool) -> some View {
        Text(question.text)
            .font(.headline)
            .foregroundStyle(Theme.text)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, Theme.md)
        buttons {
            Button("Yes, usually") { answer(question) }
            Button("Just this once") { dismiss() }
        }
        .disabled(saving)
    }

    private func answer(_ question: UsualQuestion) {
        phase = .saving(question)
        Task {
            phase = await model.sayUsually(question) ? .confirmed(question) : .failed(question)
        }
    }

    // MARK: Parts

    /// "Wednesday’s run · 7:00 AM · 45 min"
    private var title: String {
        "\(weekday)’s \(Activity.noun(item.slot.activityType)) · \(item.slot.start.clock) · \(item.slot.minutes) min"
    }

    private var weekday: String { item.slot.start.formatted(.dateTime.weekday(.wide)) }

    /// An hour earlier, an hour or two later, or tomorrow at the same time.
    private var alternatives: [Date] {
        let calendar = model.calendar
        let start = item.slot.start
        let earliest = model.now.addingTimeInterval(15 * 60)
        let latest = calendar.date(bySettingHour: 22, minute: 0, second: 0, of: start) ?? start
        let sameDay = [-60, 60, 120]
            .compactMap { calendar.date(byAdding: .minute, value: $0, to: start) }
            .filter { $0 >= earliest && $0 <= latest }
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: start).map { [$0] } ?? []
        return sameDay + tomorrow
    }

    static func label(for date: Date, now: Date) -> String {
        let when = ActionCopy.when(date, now: now)
        return when == "tonight" || when == "today" ? date.clock : "\(when.capitalized) \(date.clock)"
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(Theme.textMuted)
            .accessibilityAddTraits(.isHeader)
            .padding(.bottom, Theme.sm)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.body)
            .foregroundStyle(Theme.textMuted)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.bottom, Theme.md)
    }

    private func row(_ text: String, note: String? = nil, action: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Button(action: action) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(text)
                        .font(.body)
                        .foregroundStyle(Theme.text)
                    if let note {
                        Text(note)
                            .font(.footnote)
                            .foregroundStyle(Theme.textMuted)
                    }
                }
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(RowPressStyle())
            Rectangle().fill(Theme.rule).frame(height: 1)
        }
    }

    /// Ghost buttons side by side, stacked at accessibility sizes.
    private func buttons(@ViewBuilder _ content: () -> some View) -> some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.sm))
            : AnyLayout(HStackLayout(spacing: Theme.sm))
        return layout { content() }
            .buttonStyle(GhostButtonStyle())
    }
}
