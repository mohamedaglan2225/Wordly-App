import Foundation
import Observation

/// Simple, non-relational user state backed by `UserDefaults`.
///
/// Everything here is a flag or a small selection set — the kind of state
/// `@AppStorage` covers. It is modelled as one observable object rather than
/// scattered `@AppStorage` properties so that there is a single source of
/// truth, and so tests and UI tests can inject an isolated defaults suite.
///
/// Each preference is separately observed, hydrated from `UserDefaults` at init
/// and written back in `didSet`, so a per-swipe write (the last-viewed word)
/// does not invalidate readers of unrelated keys.
@Observable
final class UserPreferences {

    private enum Key {
        static let hasCompletedOnboarding = "onboarding.completed"
        static let selectedLevel = "onboarding.level"
        static let selectedInterests = "onboarding.interests"
        static let onboardingStep = "onboarding.step"
        static let lastViewedWordID = "vocabulary.lastViewedWordID"
        static let hasCompletedSwipeTutorial = "vocabulary.swipeTutorialCompleted"

        static let all = [
            hasCompletedOnboarding, selectedLevel, selectedInterests,
            onboardingStep, lastViewedWordID, hasCompletedSwipeTutorial,
        ]

        /// Keys nothing reads any more. Cleared on reset so a stale value
        /// cannot linger in a user's defaults.
        static let legacy = ["onboarding.goals"]
    }

    @ObservationIgnored private let defaults: UserDefaults

    // MARK: Onboarding

    var hasCompletedOnboarding: Bool {
        didSet { defaults.set(hasCompletedOnboarding, forKey: Key.hasCompletedOnboarding) }
    }

    var selectedLevel: VocabularyLevel? {
        didSet { write(selectedLevel?.rawValue, forKey: Key.selectedLevel) }
    }

    var selectedInterests: Set<Interest> {
        didSet { defaults.set(selectedInterests.map(\.rawValue).sorted(), forKey: Key.selectedInterests) }
    }

    /// Where the user had reached in onboarding, so force-quitting mid-flow
    /// resumes on the same screen.
    ///
    /// Stored as the step's string raw value, not an index: adding or removing
    /// a step cannot repoint an old value at a different screen. Anything
    /// unrecognised decodes to `nil` and falls back to Welcome.
    var onboardingStep: OnboardingStep? {
        didSet { write(onboardingStep?.rawValue, forKey: Key.onboardingStep) }
    }

    // MARK: Vocabulary session

    /// The word the user was last looking at, restored on relaunch.
    var lastViewedWordID: String? {
        didSet { write(lastViewedWordID, forKey: Key.lastViewedWordID) }
    }

    /// Whether the first-use swipe hint has been dismissed for good.
    var hasCompletedSwipeTutorial: Bool {
        didSet { defaults.set(hasCompletedSwipeTutorial, forKey: Key.hasCompletedSwipeTutorial) }
    }

    // MARK: Lifecycle

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        hasCompletedOnboarding = defaults.bool(forKey: Key.hasCompletedOnboarding)
        selectedLevel = defaults.string(forKey: Key.selectedLevel).flatMap(VocabularyLevel.init(rawValue:))
        selectedInterests = Set((defaults.stringArray(forKey: Key.selectedInterests) ?? []).compactMap(Interest.init(rawValue:)))
        onboardingStep = defaults.string(forKey: Key.onboardingStep).flatMap(OnboardingStep.init(rawValue:))
        lastViewedWordID = defaults.string(forKey: Key.lastViewedWordID)
        hasCompletedSwipeTutorial = defaults.bool(forKey: Key.hasCompletedSwipeTutorial)
    }

    /// Clears every stored preference. Used by the UI test launch argument.
    func reset() {
        // Assign first so observers see the cleared values, then remove the keys
        // outright so nothing is left behind on disk.
        hasCompletedOnboarding = false
        selectedLevel = nil
        selectedInterests = []
        onboardingStep = nil
        lastViewedWordID = nil
        hasCompletedSwipeTutorial = false

        for key in Key.all + Key.legacy {
            defaults.removeObject(forKey: key)
        }
    }

    // MARK: Private

    /// Writes an optional, removing the key entirely when the value is `nil` so
    /// absence and "stored nil" never diverge.
    private func write(_ value: String?, forKey key: String) {
        if let value {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
