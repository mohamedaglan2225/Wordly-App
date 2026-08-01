import SwiftUI

/// Step 1 — why the user is learning. Multiple selection, at least one required.
struct LearningGoalsView: View {
    @Bindable var viewModel: OnboardingViewModel

    var body: some View {
        OnboardingScaffold(
            stepIndex: 0,
            totalSteps: 3,
            title: "Why are you learning?",
            subtitle: "Select all that apply.",
            onBack: viewModel.goBack
        ) {
            VStack(spacing: WordlySpacing.sm) {
                ForEach(LearningGoal.allCases) { goal in
                    SelectionCard(
                        title: goal.title,
                        description: goal.detail,
                        isSelected: viewModel.selectedGoals.contains(goal),
                        style: .checkbox
                    ) {
                        viewModel.toggleGoal(goal)
                    }
                    .accessibilityIdentifier(AccessibilityID.goalCard(goal.id))
                }
            }
        } footer: {
            PrimaryButton(
                title: "Continue",
                isEnabled: viewModel.canContinueFromGoals,
                accessibilityHintWhenDisabled: "Select at least one goal to continue",
                action: viewModel.advance
            )
            .accessibilityIdentifier(AccessibilityID.onboardingContinue)
        }
    }
}

#Preview {
    ZStack {
        AtmosphereBackground(theme: .warm)
        LearningGoalsView(
            viewModel: OnboardingViewModel(
                preferences: AppDependencies.preview.preferences,
                haptics: .noop
            )
        )
    }
    .preferredColorScheme(.dark)
}
