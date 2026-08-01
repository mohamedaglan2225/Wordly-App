import SwiftUI

/// Step 2 — self-reported level. Exactly one selection, required.
struct VocabularyLevelView: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        OnboardingScaffold(
            stepIndex: 1,
            totalSteps: 3,
            title: "What's your level?",
            subtitle: "No tests — just pick what feels right.",
            onBack: viewModel.goBack
        ) {
            VStack(spacing: WordlySpacing.sm) {
                ForEach(VocabularyLevel.allCases) { level in
                    SelectionCard(
                        title: level.title,
                        description: level.detail,
                        isSelected: viewModel.selectedLevel == level,
                        style: .radio
                    ) {
                        viewModel.selectLevel(level)
                    }
                    .accessibilityIdentifier(AccessibilityID.levelCard(level.id))
                }
            }
            // Radio-group semantics: VoiceOver reads the options as one set of
            // mutually exclusive choices rather than four unrelated buttons.
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Vocabulary level")
            .accessibilityValue(viewModel.selectedLevel?.title ?? "No level selected")
        } footer: {
            PrimaryButton(
                title: "Continue",
                isEnabled: viewModel.canContinueFromLevel,
                accessibilityHintWhenDisabled: "Select a level to continue",
                action: viewModel.advance
            )
            .accessibilityIdentifier(AccessibilityID.onboardingContinue)
        }
    }
}

#Preview {
    ZStack {
        AtmosphereBackground(theme: .violet)
        VocabularyLevelView(
            viewModel: OnboardingViewModel(
                preferences: AppDependencies.preview.preferences,
                haptics: .noop
            )
        )
    }
    .preferredColorScheme(.dark)
}
