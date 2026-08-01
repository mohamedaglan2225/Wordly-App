import SwiftUI

/// First screen: the Wordly identity, the promise, and a single way forward.
struct WelcomeView: View {
    let onGetStarted: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var monogramSize = WordlyTypography.DisplaySize.monogram
    @ScaledMetric(relativeTo: .title) private var headlineSize = WordlyTypography.DisplaySize.welcome

    @State private var hasAppeared = false

    var body: some View {
        VStack(spacing: 0) {
            CenteredScrollView {
                VStack(spacing: WordlySpacing.xxl) {
                    monogram
                        .entrance(hasAppeared, delay: 0, reduceMotion: reduceMotion)

                    VStack(spacing: WordlySpacing.md) {
                        headline
                            .entrance(hasAppeared, delay: 0.08, reduceMotion: reduceMotion)

                        Text("Discover meaningful words every day and make them yours — naturally.")
                            .font(.body)
                            .foregroundStyle(WordlyColor.textSecondary)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: 300)
                            .fixedSize(horizontal: false, vertical: true)
                            .entrance(hasAppeared, delay: 0.16, reduceMotion: reduceMotion)
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, WordlySpacing.lg)
            }

            PrimaryButton(title: "Get Started", action: onGetStarted)
                .accessibilityIdentifier(AccessibilityID.welcomeGetStarted)
                .entrance(hasAppeared, delay: 0.24, reduceMotion: reduceMotion)
        }
        .padding(.horizontal, WordlySpacing.screenGutter)
        .padding(.top, WordlySpacing.xxl)
        .padding(.bottom, WordlySpacing.xl)
        .onAppear {
            withAnimation(WordlyMotion.resolve(.easeOut(duration: 0.4), reduceMotion: reduceMotion)) {
                hasAppeared = true
            }
        }
    }

    /// A "W" set in New York italic inside a hairline ring, with a single
    /// accent dot — the typographic mark from the design, rebuilt with shapes.
    private var monogram: some View {
        ZStack {
            Circle()
                .fill(WordlyColor.surfaceRaised)
            Circle()
                .strokeBorder(WordlyColor.border, lineWidth: 1)

            Text("W")
                .font(WordlyTypography.display(monogramSize, weight: .light))
                .italic()
                .foregroundStyle(WordlyColor.textPrimary)

            Circle()
                .fill(WordlyColor.accent)
                .frame(width: 10, height: 10)
                .wordlyShadow(WordlyShadow.accentGlow)
                .offset(x: 40, y: 40)
        }
        .frame(width: 136, height: 136)
        .accessibilityHidden(true)
    }

    private var headline: some View {
        VStack(spacing: 0) {
            Text("Build your vocabulary,")
                .font(WordlyTypography.display(headlineSize))
            Text("one word at a time.")
                .font(WordlyTypography.display(headlineSize, weight: .light))
                .italic()
        }
        .foregroundStyle(WordlyColor.textPrimary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Wordly. Build your vocabulary, one word at a time.")
        .accessibilityAddTraits(.isHeader)
    }
}

private extension View {
    /// Staggered fade-and-rise entrance. Reduce Motion keeps only the fade.
    func entrance(_ isVisible: Bool, delay: Double, reduceMotion: Bool) -> some View {
        opacity(isVisible ? 1 : 0)
            .motionOffset(y: isVisible ? 0 : 22, reduceMotion: reduceMotion)
            .animation(
                WordlyMotion.resolve(.easeOut(duration: 0.42), reduceMotion: reduceMotion)
                    .delay(WordlyMotion.resolve(delay: delay, reduceMotion: reduceMotion)),
                value: isVisible
            )
    }
}

#Preview {
    ZStack {
        AtmosphereBackground(theme: .violet)
        WelcomeView {}
    }
    .preferredColorScheme(.dark)
}
