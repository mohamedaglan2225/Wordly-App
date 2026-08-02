import SwiftUI

/// Step 2 — optional topics. Multiple selection, nothing required.
///
/// When nothing is selected the way forward is a low-emphasis text action
/// rather than a full-width primary button, so skipping never looks like the
/// recommended path — and skipping is safe, because ``FeedRanker`` only
/// reorders on these answers, it never filters on them.
struct InterestsView: View {
    @Bindable var viewModel: OnboardingViewModel

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        OnboardingScaffold(
            stepIndex: 1,
            totalSteps: OnboardingStep.questionCount,
            title: "What interests you?",
            subtitle: "Choose a few topics — they decide which words come first.",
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
