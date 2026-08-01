import SwiftUI

/// Chooses between onboarding and the vocabulary feed, based on the persisted
/// onboarding flag. This is the app's only routing decision.
struct RootView: View {
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            if dependencies.preferences.hasCompletedOnboarding {
                VocabularyFeedView()
                    .transition(transition)
            } else {
                OnboardingFlowView()
                    .transition(transition)
            }
        }
        .animation(
            WordlyMotion.resolve(.easeInOut(duration: 0.40), reduceMotion: reduceMotion),
            value: dependencies.preferences.hasCompletedOnboarding
        )
        .background(WordlyColor.background.ignoresSafeArea())
    }

    private var transition: AnyTransition {
        reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 1.02))
    }
}

#Preview {
    RootView()
        .environment(AppDependencies.preview)
        .preferredColorScheme(.dark)
}
