import SwiftUI

/// Changing a planned workout (learning loop plan, D7): other times, Shorter,
/// Keep it easy and Not today as flat rows, then one optional question in the
/// same sheet, "usually, or just this once?" (Part 3: D42, D44, D45). A workout
/// Evergreen changed from what it learned can be put back, or the learning
/// stopped, here (D9, D11); a skipped one can be put back. Nothing in the sheet
/// uses the accent: these are the person's choices, not the agent's.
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
        if let skipped = model.skipAction(for: item) {
            skippedChoices(skipped)
        } else {
            label("Another time")
            Rectangle().fill(Theme.rule).frame(height: 1)
            ForEach(alternatives, id: \.self) { start in
                row(Self.label(for: start, now: model.now)) { pick(start) }
            }
            let lengths = AppModel.shorterLengths(for: item.slot.minutes)
            if !lengths.isEmpty {
                group("Shorter")
                ForEach(lengths, id: \.self) { minutes in
                    row(model.shorterLabel(for: item, minutes: minutes)) { shorten(to: minutes) }
                }
            }
            if !model.isKeptEasy(item) {
                group("Easier")
                row("Keep it easy", note: Intensity.cue(.easy)) { keepEasy() }
            }
            group("Not today")
            row("Skip this one", note: "Nothing is booked in its place.") {
                model.skip(item)
                dismiss()
            }
            learnedChoices
        }
    }

    /// What Evergreen changed from what it learned: one Put it back for all of it,
    /// and a Stop row for each answer behind it (D9, D11, Part 3).
    @ViewBuilder
    private var learnedChoices: some View {
        let learned = model.learnedActions(for: item)
        if !learned.isEmpty {
            let slot = model.learnedMove(for: item)
            let moved = slot.map { $0.before?.start != $0.after?.start } ?? false
            group(moved ? "Evergreen moved this one" : "Evergreen changed this one")
            row(putBackLabel(slot, moved: moved)) {
                model.putBack(item)
                dismiss()
            }
            if moved, let before = slot?.before {
                row("Stop moving \(weekday)s to \(item.slot.start.clock)",
                    note: stopFailed ? "Couldn’t do that. Try again." : "Forgets what you said about \(before.start.clock).") {
                    stop { await model.stopUsual(behind: item) }
                }
            }
            if model.answer(.length, for: item) != nil, learned.contains(where: { $0.kind == .shrink || $0.kind == .move }) {
                row("Stop cutting \(runs)", note: stopFailed ? "Couldn’t do that. Try again." : nil) {
                    stop { await model.stopAnswer(.length, behind: item) }
                }
            }
            if learned.contains(where: { $0.kind == .ease }) {
                row("Stop keeping \(runs) easy", note: stopFailed ? "Couldn’t do that. Try again." : nil) {
                    stop { await model.stopAnswer(.easy, behind: item) }
                }
            }
        }
    }

    /// A skipped workout: Put it back until it would have started (D45), and for one
    /// Evergreen left off, Bring back to end that (D54).
    @ViewBuilder
    private func skippedChoices(_ skipped: AgentAction) -> some View {
        label("Skipped")
        Rectangle().fill(Theme.rule).frame(height: 1)
        row("Put it back") {
            model.undo(skipped)
            dismiss()
        }
        if model.isLearned(skipped) {
            row("Bring back \(runs)", note: stopFailed ? "Couldn’t do that. Try again." : "Forgets that you said to leave them off.") {
                stop { await model.stopAnswer(.off, behind: item) }
            }
        }
    }

    private func putBackLabel(_ slot: AgentAction?, moved: Bool) -> String {
        guard let before = slot?.before else { return "Put it back" }
        return moved ? "Put it back to \(before.start.clock)" : "Put it back to \(before.minutes) min"
    }

    private func shorten(to minutes: Int) {
        let question = UsualQuestion(item: item, shortenedTo: minutes)
        model.shorten(item, to: minutes)
        phase = .asking(question)
    }

    private func keepEasy() {
        let question = UsualQuestion(easing: item)
        model.ease(item)
        phase = .asking(question)
    }

    private func stop(_ forget: @escaping () async -> Bool) {
        Task {
            if await forget() { dismiss() } else { stopFailed = true }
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

    /// "Wednesday runs"
    private var runs: String { "\(weekday) \(Activity.noun(item.slot.activityType))s" }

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

    /// A group label with the space and rule above its rows.
    @ViewBuilder
    private func group(_ text: String) -> some View {
        label(text)
            .padding(.top, Theme.lg)
        Rectangle().fill(Theme.rule).frame(height: 1)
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
