import SwiftUI

/// One planned workout: the day (with a "Moved" badge when the agent moved
/// it), what and how long, and the time. Tapping an upcoming one opens the
/// change sheet. Missed ones are muted, never red (design D7); so are skipped
/// ones, which say "Skipped" and open the sheet to put them back (learning loop D45).
struct PlanRow: View {
    let item: PlanItem
    var skipped = false

    @Environment(AppModel.self) private var model
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var picking = false

    var body: some View {
        if canMove {
            Button(action: pick) { row(showsChevron: true) }
                .buttonStyle(RowPressStyle())
                .accessibilityHint(skipped ? "Puts this workout back" : "Changes this workout")
                .pickAnotherTime(for: item, isPresented: $picking)
        } else {
            row(showsChevron: false)
        }
    }

    /// Done and missed workouts stay put; upcoming ones can move. A swap
    /// keeps its training plan's time (Undo is on its card).
    private var canMove: Bool {
        if skipped { return item.slot.start > model.now }
        return item.source != .swap && item.source != .returnSession && model.completion(for: item) == nil && !isMissed && item.slot.start > model.now
    }

    /// Missed or skipped: the row is muted.
    private var muted: Bool { isMissed || skipped }

    private func pick() {
        picking = true
    }

    /// At accessibility sizes the time drops under the day, so neither column
    /// squeezes the other (design G6).
    private var stacked: Bool { typeSize.isAccessibilitySize }

    private func row(showsChevron: Bool) -> some View {
        let layout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.xs))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Theme.md))
        let dayLayout = stacked
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Theme.xs))
            : AnyLayout(HStackLayout(spacing: Theme.sm))
        return layout {
            VStack(alignment: .leading, spacing: 2) {
                dayLayout {
                    Text(item.slot.start.formatted(.dateTime.weekday(.wide)))
                        .font(.body.weight(.medium))
                        .foregroundStyle(muted ? Theme.textMuted : Theme.text)
                        .strikethrough(isMissed, color: Theme.textMuted)
                    if item.source == .returnSession {
                        Badge(text: "Return")
                    } else if item.source == .swap {
                        Badge(text: "Changed")
                    } else if !skipped, let badge = model.changeBadge(for: item) {
                        Badge(text: badge)
                    }
                }
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(Theme.textMuted)
                if !skipped, let reason = model.reason(for: item), !isMissed, model.completion(for: item) == nil {
                    Text(reason)
                        .font(.footnote)
                        .foregroundStyle(Theme.text)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.top, 2)
                }
            }
            if !stacked { Spacer(minLength: Theme.sm) }
            VStack(alignment: stacked ? .leading : .trailing, spacing: 2) {
                Text(item.slot.start.clock)
                    .font(.body.monospacedDigit())
                    .foregroundStyle(muted ? Theme.textMuted : Theme.text)
                status
            }
            if showsChevron && !stacked {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.textMuted)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 14)
        .frame(minHeight: 44)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    /// "Strength · 30 min · Demo Gym"
    private var detail: String {
        if item.source == .swap, let title = model.swapTitles[item.id] { return title }
        if item.source == .returnSession, let title = model.returnTitles[item.id] { return title }
        var parts = [Activity.title(item.slot.activityType), "\(item.slot.minutes) min"]
        if let place = item.slot.place { parts.append(place) }
        // The guess (D8, D17): only for a workout still ahead.
        if !muted, model.completion(for: item) == nil, let intensity = model.intensity(for: item) {
            parts.append(intensity.rowPhrase)
        }
        return parts.joined(separator: " · ")
    }

    private var isMissed: Bool { !skipped && model.isMissed(item) }

    @ViewBuilder
    private var status: some View {
        if model.completion(for: item) != nil {
            Label("Done", systemImage: "checkmark.circle.fill")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.success)
        } else if skipped {
            Text("Skipped")
                .font(.footnote)
                .foregroundStyle(Theme.textMuted)
        } else if isMissed {
            Text("Next time")
                .font(.footnote)
                .foregroundStyle(Theme.textMuted)
        }
    }
}
