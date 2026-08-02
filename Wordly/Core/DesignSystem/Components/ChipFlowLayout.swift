import SwiftUI

/// Wrapping flow layout: lays subviews left to right, starting a new line when
/// the next one would not fit.
///
/// A real `Layout` rather than a hand-computed grid so the content reflows
/// correctly at every Dynamic Type size and screen width.
///
/// Subviews are measured against the available width, never unconstrained: at
/// accessibility text sizes a single chip can be wider than the screen, and
/// would otherwise be placed at its natural size and run off the edge.
struct ChipFlowLayout: Layout {
    var spacing: CGFloat
    var lineSpacing: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        let rows = arrange(subviews: subviews, maxWidth: maxWidth)
        let height = rows.reduce(into: CGFloat.zero) { total, row in
            total += row.height
        } + lineSpacing * CGFloat(max(0, rows.count - 1))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: min(width, maxWidth), height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let rows = arrange(subviews: subviews, maxWidth: bounds.width)
        var y = bounds.minY

        for row in rows {
            var x = bounds.minX
            for item in row.items {
                subviews[item.index].place(
                    at: CGPoint(x: x, y: y),
                    anchor: .topLeading,
                    proposal: ProposedViewSize(item.size)
                )
                x += item.size.width + spacing
            }
            y += row.height + lineSpacing
        }
    }

    private struct Row {
        var items: [(index: Int, size: CGSize)] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func arrange(subviews: Subviews, maxWidth: CGFloat) -> [Row] {
        var rows: [Row] = []
        var current = Row()

        for index in subviews.indices {
            // Offering the available width — rather than `.unspecified` — lets a
            // long label wrap inside its chip instead of overflowing the row.
            let proposedWidth = maxWidth.isFinite ? maxWidth : nil
            var size = subviews[index].sizeThatFits(ProposedViewSize(width: proposedWidth, height: nil))
            if maxWidth.isFinite {
                size.width = min(size.width, maxWidth)
            }

            let projectedWidth = current.items.isEmpty ? size.width : current.width + spacing + size.width

            if !current.items.isEmpty, projectedWidth > maxWidth {
                rows.append(current)
                current = Row()
            }

            current.width = current.items.isEmpty ? size.width : current.width + spacing + size.width
            current.height = max(current.height, size.height)
            current.items.append((index, size))
        }

        if !current.items.isEmpty {
            rows.append(current)
        }
        return rows
    }
}

#Preview {
    ChipFlowLayout(spacing: WordlySpacing.xs, lineSpacing: WordlySpacing.xs) {
        ForEach(Interest.allCases) { interest in
            InterestChip(title: interest.title, isSelected: interest == .science) {}
        }
    }
    .padding()
    .background(WordlyColor.background)
}
