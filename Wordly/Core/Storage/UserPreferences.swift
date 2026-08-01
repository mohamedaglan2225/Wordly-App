import Foundation
import Observation

/// Simple, non-relational user state backed by `UserDefaults`.
///
/// Everything here is a flag or a small selection set — the kind of state
/// `@AppStorage` covers. It is modelled as one observable object rather than
/// scattered `@AppStorage` properties so that there is a single source of
/// truth, and so tests and UI tests can inject an isolated defaults suite.
@Observable
final class UserPreferences {

    private enum Key {
        static let hasCompletedOnboarding = "onboarding.completed"
        static let selectedGoals = "onboarding.goals"
        static let selectedLevel = "onboarding.level"
        static let selectedInterests = "onboarding.interests"
        static let lastViewedWordID = "vocabulary.lastViewedWordID"
        static let hasCompletedSwipeTutorial = "vocabulary.swipeTutorialCompleted"

        static let all = [
            hasCompletedOnboarding, selectedGoals, selectedLevel,
            selectedInterests, lastViewedWordID, hasCompletedSwipeTutorial,
        ]
    }

    @ObservationIgnored private let defaults: UserDefaults

    /// The values themselves live in `UserDefaults`, so this counter is what
    /// Observation actually tracks: every getter reads it to register a
    /// dependency and every setter bumps it to publish a change.
    private var revision: Int = 0

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    // MARK: Onboarding

    var hasCompletedOnboarding: Bool {
        get { tracked { defaults.bool(forKey: Key.hasCompletedOnboarding) } }
        set { publish { defaults.set(newValue, forKey: Key.hasCompletedOnboarding) } }
    }

    var selectedGoals: Set<LearningGoal> {
        get {
            tracked {
                let raw = defaults.stringArray(forKey: Key.selectedGoals) ?? []
                return Set(raw.compactMap(LearningGoal.init(rawValue:)))
            }
        }
        set {
            publish { defaults.set(newValue.map(\.rawValue).sorted(), forKey: Key.selectedGoals) }
        }
    }

    var selectedLevel: VocabularyLevel? {
        get {
            tracked { defaults.string(forKey: Key.selectedLevel).flatMap(VocabularyLevel.init(rawValue:)) }
        }
        set {
            publish {
                if let newValue {
                    defaults.set(newValue.rawValue, forKey: Key.selectedLevel)
                } else {
                    defaults.removeObject(forKey: Key.selectedLevel)
                }
            }
        }
    }

    var selectedInterests: Set<Interest> {
        get {
            tracked {
                let raw = defaults.stringArray(forKey: Key.selectedInterests) ?? []
                return Set(raw.compactMap(Interest.init(rawValue:)))
            }
        }
        set {
            publish { defaults.set(newValue.map(\.rawValue).sorted(), forKey: Key.selectedInterests) }
        }
    }

    // MARK: Vocabulary session

    /// The word the user was last looking at, restored on relaunch.
    var lastViewedWordID: String? {
        get { tracked { defaults.string(forKey: Key.lastViewedWordID) } }
        set {
            publish {
                if let newValue {
                    defaults.set(newValue, forKey: Key.lastViewedWordID)
                } else {
                    defaults.removeObject(forKey: Key.lastViewedWordID)
                }
            }
        }
    }

    /// Whether the first-use swipe hint has been dismissed for good.
    var hasCompletedSwipeTutorial: Bool {
        get { tracked { defaults.bool(forKey: Key.hasCompletedSwipeTutorial) } }
        set { publish { defaults.set(newValue, forKey: Key.hasCompletedSwipeTutorial) } }
    }

    // MARK: Lifecycle

    /// Clears every stored preference. Used by the UI test launch argument.
    func reset() {
        publish {
            for key in Key.all {
                defaults.removeObject(forKey: key)
            }
        }
    }

    // MARK: Observation plumbing

    private func tracked<T>(_ read: () -> T) -> T {
        _ = revision
        return read()
    }

    private func publish(_ write: () -> Void) {
        write()
        revision &+= 1
    }
}
