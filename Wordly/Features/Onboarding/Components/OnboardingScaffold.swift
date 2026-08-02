import SwiftUI

/// Shared chrome for the onboarding question screens: back button, step dots,
/// heading block, scrollable content and a footer action.
struct OnboardingScaffold<Content: View, Footer: View>: View {
    let stepIndex: Int
    let totalSteps: Int
    let title: String
    let subtitle: String
    let onBack: () -> Void
    @ViewBuilder let content: () -> Content
    @ViewBuilder let footer: () -> Footer

    /// The serif display face is a fixed-size system font, so it needs an
    /// explicit scaled metric to track Dynamic Type alongside the body copy.
    @ScaledMetric(relativeTo: .title) private var titleSize = WordlyTypography.DisplaySize.heading

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(spacing: 0) {
            navigationRow

            if dynamicTypeSize.isAccessibilitySize {
                // One scrolling column. A pinned footer works at normal sizes,
                // but at accessibility sizes the action can grow to three lines
                // and leave the options themselves a sliver of the screen to
                // live in — so the footer scrolls with the content instead.
                ScrollView {
                    VStack(alignment: .leading, spacing: WordlySpacing.xl) {
                        headingBlock
                        content()
                        footer()
                    }
                    .padding(.bottom, WordlySpacing.md)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)
            } else {
                // Heading scrolls with the options so it does not take room
                // from them.
                ScrollView {
                    VStack(alignment: .leading, spacing: WordlySpacing.xl) {
                        headingBlock
                        content()
                    }
                    .padding(.bottom, WordlySpacing.md)
                }
                .scrollIndicators(.hidden)
                .scrollBounceBehavior(.basedOnSize)

                footer()
                    .padding(.top, WordlySpacing.md)
            }
        }
        .padding(.horizontal, WordlySpacing.screenGutter)
        .padding(.top, WordlySpacing.md)
        .padding(.bottom, WordlySpacing.xl)
    }

    private var navigationRow: some View {
        HStack {
            BackButton(action: onBack)
            Spacer()
            StepDotsIndicator(total: totalSteps, current: stepIndex)
            Spacer()
            // Balances the back button so the dots stay centred.
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.bottom, WordlySpacing.xl)
    }

    private var headingBlock: some View {
        VStack(alignment: .leading, spacing: WordlySpacing.xxs + 2) {
            Text(title)
                .font(WordlyTypography.display(titleSize))
                .foregroundStyle(WordlyColor.textPrimary)
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle)
                .font(.subheadline)
                .foregroundStyle(WordlyColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}
