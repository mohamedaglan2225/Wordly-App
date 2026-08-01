import SwiftUI

/// Final onboarding screen: confirmation, a summary of the user's choices, and
/// the way into the main experience.
struct OnboardingCompletionView: View {
    @Bindable var viewModel: OnboardingViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .title) private var titleSize = WordlyTypography.DisplaySize.completion

    @State private var isAnimating = false

    var body: some View {
        VStack(spacing: 0) {
            CenteredScrollView {
                VStack(spacing: WordlySpacing.xxl) {
                    CompletionRing(isAnimating: isAnimating)

                    VStack(spacing: WordlySpacing.xs) {
                        headline
                        Text(viewModel.personalizationSummary)
                            .font(.subheadline)
                            .foregroundStyle(WordlyColor.textSecondary)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .opacity(isAnimating ? 1 : 0)
                    .motionOffset(y: isAnimating ? 0 : 16, reduceMotion: reduceMotion)
                    .animation(
                        WordlyMotion.resolve(.easeOut(duration: 0.38), reduceMotion: reduceMotion)
                            .delay(WordlyMotion.resolve(delay: 0.22, reduceMotion: reduceMotion)),
                        value: isAnimating
                    )
                }
                .frame(maxWidth: .infinity)
                .padding(.horizontal, WordlySpacing.screenGutter)
                .padding(.vertical, WordlySpacing.lg)
            }

            PrimaryButton(title: "Start Learning") {
                viewModel.finish()
            }
            .accessibilityIdentifier(AccessibilityID.startLearning)
            .opacity(isAnimating ? 1 : 0)
            .motionOffset(y: isAnimating ? 0 : 14, reduceMotion: reduceMotion)
            .animation(
                WordlyMotion.resolve(.easeOut(duration: 0.38), reduceMotion: reduceMotion)
                    .delay(WordlyMotion.resolve(delay: 0.40, reduceMotion: reduceMotion)),
                value: isAnimating
            )
            .padding(.horizontal, WordlySpacing.screenGutter)
        }
        .padding(.top, WordlySpacing.xxl)
        .padding(.bottom, WordlySpacing.xl)
        .task {
            guard !isAnimating else { return }
            isAnimating = true
            // Fires as the ring completes its sweep, not on appear.
            try? await Task.sleep(for: .milliseconds(520))
            viewModel.celebrateCompletion()
        }
    }

    private var headline: some View {
        VStack(spacing: 0) {
            Text("Your experience")
                .font(WordlyTypography.display(titleSize))
            Text("is ready.")
                .font(WordlyTypography.display(titleSize, weight: .light))
                .italic()
        }
        .foregroundStyle(WordlyColor.textPrimary)
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Your experience is ready")
        .accessibilityAddTraits(.isHeader)
    }
}

#Preview {
    ZStack {
        AtmosphereBackground(theme: .violet)
        OnboardingCompletionView(
            viewModel: OnboardingViewModel(
                preferences: AppDependencies.preview.preferences,
                haptics: .noop
            )
        )
    }
    .preferredColorScheme(.dark)
}
