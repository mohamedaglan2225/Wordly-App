import SwiftUI

/// Shared chrome for the three question screens: back button, step dots,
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

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                BackButton(action: onBack)
                Spacer()
                StepDotsIndicator(total: totalSteps, current: stepIndex)
                Spacer()
                // Balances the back button so the dots stay centred.
                Color.clear.frame(width: 44, height: 44)
            }
            .padding(.bottom, WordlySpacing.xl)

            // The heading scrolls with the options rather than sitting above
            // them: at accessibility text sizes a fixed heading block would
            // leave no room for the choices themselves.
            ScrollView {
                VStack(alignment: .leading, spacing: WordlySpacing.xl) {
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

                    content()
                }
                .padding(.bottom, WordlySpacing.md)
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)

            footer()
                .padding(.top, WordlySpacing.md)
        }
        .padding(.horizontal, WordlySpacing.screenGutter)
        .padding(.top, WordlySpacing.md)
        .padding(.bottom, WordlySpacing.xl)
    }
}
