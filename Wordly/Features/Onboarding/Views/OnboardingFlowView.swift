import SwiftUI

/// Hosts the linear onboarding flow and its directional screen transitions.
struct OnboardingFlowView: View {
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var viewModel: OnboardingViewModel?

    var body: some View {
        ZStack {
            AtmosphereBackground(theme: backgroundTheme)

            if let viewModel {
                Group {
                    switch viewModel.step {
                    case .welcome:
                        WelcomeView(onGetStarted: viewModel.advance)
                    case .goals:
                        LearningGoalsView(viewModel: viewModel)
                    case .level:
                        VocabularyLevelView(viewModel: viewModel)
                    case .interests:
                        InterestsView(viewModel: viewModel)
                    case .completion:
                        OnboardingCompletionView(viewModel: viewModel)
                    }
                }
                .id(viewModel.step)
                .transition(screenTransition(movingForward: viewModel.isMovingForward))
                .animation(
                    WordlyMotion.resolve(.screen, reduceMotion: reduceMotion),
                    value: viewModel.step
                )
            }
        }
        .task {
            guard viewModel == nil else { return }
            viewModel = OnboardingViewModel(
                preferences: dependencies.preferences,
                haptics: dependencies.haptics
            )
        }
    }

    private var backgroundTheme: AtmosphereTheme {
        guard let viewModel else { return .violet }
        if viewModel.step == .goals, let goalTheme = viewModel.goalsAtmosphere {
            return goalTheme
        }
        return .violet
    }

    /// Forward navigation slides in from the trailing edge; back navigation
    /// from the leading edge. Reduce Motion gets a plain crossfade.
    private func screenTransition(movingForward: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .move(edge: movingForward ? .trailing : .leading).combined(with: .opacity),
            removal: .move(edge: movingForward ? .leading : .trailing).combined(with: .opacity)
        )
    }
}

#Preview {
    OnboardingFlowView()
        .environment(AppDependencies.preview)
        .preferredColorScheme(.dark)
}
