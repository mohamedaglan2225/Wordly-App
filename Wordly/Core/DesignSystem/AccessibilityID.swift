import Foundation

/// Stable accessibility identifiers shared by the app and the UI test target.
///
/// Keeping them in one place means a copy change never breaks a UI test.
enum AccessibilityID {
    // Onboarding
    static let welcomeGetStarted = "onboarding.welcome.getStarted"
    static let onboardingContinue = "onboarding.continue"
    static let onboardingSkipInterests = "onboarding.interests.continueWithout"
    static let onboardingBack = "onboarding.back"
    static let startLearning = "onboarding.completion.startLearning"
    static func goalCard(_ id: String) -> String { "onboarding.goal.\(id)" }
    static func levelCard(_ id: String) -> String { "onboarding.level.\(id)" }
    static func interestChip(_ id: String) -> String { "onboarding.interest.\(id)" }

    // Vocabulary
    static let vocabularyFeed = "vocabulary.feed"
    static let revealButton = "vocabulary.reveal"
    static let definitionPanel = "vocabulary.definitionPanel"
    static let definitionText = "vocabulary.definition"
    static let bookmarkButton = "vocabulary.bookmark"
    static let listenButton = "vocabulary.listen"
    static let nextWordButton = "vocabulary.nextWord"
    static let knewItButton = "vocabulary.assessment.knewIt"
    static let stillLearningButton = "vocabulary.assessment.stillLearning"
    static let saveForLaterButton = "vocabulary.assessment.saveForLater"
    static let progressLabel = "vocabulary.progressLabel"
    static let heroWord = "vocabulary.word"
    static let toast = "vocabulary.toast"
    static let retryButton = "vocabulary.retry"
    static let reloadButton = "vocabulary.reload"
}

/// Launch arguments the UI test target uses to put the app into a known state.
enum LaunchArgument {
    /// Wipes onboarding flags and learning progress on launch.
    static let resetState = "-WordlyResetState"
    /// Disables haptics and shortens animations for deterministic UI tests.
    static let uiTesting = "-WordlyUITesting"
    /// Forces the vocabulary repository to fail, to exercise the error state.
    static let simulateLoadFailure = "-WordlySimulateLoadFailure"
    /// Forces the vocabulary repository to return no words.
    static let simulateEmpty = "-WordlySimulateEmpty"
}
