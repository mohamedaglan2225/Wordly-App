import SwiftUI

/// Step 3 — optional topics. Multiple selection, nothing required.
///
/// When nothing is selected the way forward is a low-emphasis text action
/// rather than a full-width primary button, so skipping never looks like the
/// recommended path.
struct InterestsView: View {
    @Bindable var viewModel: OnboardingViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        OnboardingScaffold(
            stepIndex: 2,
            totalSteps: 3,
            title: "What interests you?",
            subtitle: "Choose a few topics. You can always change these later.",
            onBack: viewModel.goBack
        ) {
            ChipFlowLayout(spacing: WordlySpacing.xs + 2, lineSpacing: WordlySpacing.xs + 2) {
                ForEach(Interest.allCases) { interest in
                    InterestChip(
                        title: interest.title,
                        isSelected: viewModel.selectedInterests.contains(interest)
                    ) {
                        viewModel.toggleInterest(interest)
                    }
                    .accessibilityIdentifier(AccessibilityID.interestChip(interest.id))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        } footer: {
            Group {
                if viewModel.hasSelectedInterests {
                    PrimaryButton(
                        title: "Continue · \(viewModel.selectedInterests.count) selected",
                        action: viewModel.advance
                    )
                    .accessibilityIdentifier(AccessibilityID.onboardingContinue)
                } else {
                    SecondaryButton(
                        title: "Continue without interests",
                        systemImage: "arrow.right",
                        action: viewModel.advance
                    )
                    .frame(maxWidth: .infinity)
                    .accessibilityIdentifier(AccessibilityID.onboardingSkipInterests)
                }
            }
            .animation(
                WordlyMotion.resolve(.selection, reduceMotion: reduceMotion),
                value: viewModel.hasSelectedInterests
            )
        }
    }
}

/// Wrapping flow layout for the interest chips.
///
/// `Layout` rather than a hand-computed `HStack` grid so the chips reflow
/// correctly at every Dynamic Type size and screen width.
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
            let size = subviews[index].sizeThatFits(.unspecified)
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
    ZStack {
        AtmosphereBackground(theme: .emerald)
        InterestsView(
            viewModel: OnboardingViewModel(
                preferences: AppDependencies.preview.preferences,
                haptics: .noop
            )
        )
    }
    .preferredColorScheme(.dark)
}
