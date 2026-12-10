import SwiftUI

/// Buttons side by side at equal widths. It asks for the widest one's one-line
/// width for each, so a ViewThatFits around it stacks the buttons rather than
/// wrapping one word ("Moder-ate") in a narrow card.
struct EqualWidthRow: Layout {
    var spacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard !subviews.isEmpty else { return .zero }
        let gaps = spacing * CGFloat(subviews.count - 1)
        let widest = subviews.map { $0.sizeThatFits(.unspecified).width }.max() ?? 0
        let width = proposal.width ?? widest * CGFloat(subviews.count) + gaps
        let cell = ProposedViewSize(width: (width - gaps) / CGFloat(subviews.count), height: nil)
        let height = subviews.map { $0.sizeThatFits(cell).height }.max() ?? 0
        return CGSize(width: width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let gaps = spacing * CGFloat(subviews.count - 1)
        let cell = (bounds.width - gaps) / CGFloat(max(subviews.count, 1))
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + CGFloat(index) * (cell + spacing), y: bounds.minY),
                          proposal: ProposedViewSize(width: cell, height: bounds.height))
        }
    }
}
