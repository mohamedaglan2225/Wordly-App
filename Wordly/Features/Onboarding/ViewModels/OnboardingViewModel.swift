import Foundation
import Observation

/// The steps of the onboarding flow, in order.
enum OnboardingStep: Int, CaseIterable, Identifiable {
    case welcome
    case goals
    case level
    case interests
    case completion

    var id: Int { rawValue }

    /// Index within the three-dot progress indicator, or `nil` for the screens
    /// that sit outside it (welcome and completion).
    var progressDotIndex: Int? {
        switch self {
        case .goals: 0
        case .level: 1
        case .interests: 2
        case .welcome, .completion: nil
        }
    }

    var previous: OnboardingStep? {
        OnboardingStep(rawValue: rawValue - 1)
    }

    var next: OnboardingStep? {
        OnboardingStep(rawValue: rawValue + 1)
    }
}

/// Owns onboarding navigation and selection state.
///
/// Selections are written straight through to ``UserPreferences`` so that
/// stepping backwards — or being interrupted entirely — never loses them.
@Observable
final class OnboardingViewModel {

    private(set) var step: OnboardingStep = .welcome
    /// Direction of the last navigation, used to pick the transition edge.
    private(set) var isMovingForward = true

    @ObservationIgnored private let preferences: UserPreferences
    @ObservationIgnored private let haptics: HapticsClient

    init(preferences: UserPreferences, haptics: HapticsClient) {
        self.preferences = preferences
        self.haptics = haptics
    }

    // MARK: Selections

    var selectedGoals: Set<LearningGoal> { preferences.selectedGoals }
    var selectedLevel: VocabularyLevel? { preferences.selectedLevel }
    var selectedInterests: Set<Interest> { preferences.selectedInterests }

    var canContinueFromGoals: Bool { !selectedGoals.isEmpty }
    var canContinueFromLevel: Bool { selectedLevel != nil }
    var hasSelectedInterests: Bool { !selectedInterests.isEmpty }

    /// The atmosphere used to tint the goals screen — the first selected goal,
    /// or the default theme when nothing is selected yet.
    var goalsAtmosphere: AtmosphereTheme? {
        LearningGoal.allCases.first(where: selectedGoals.contains)?.atmosphere
    }

    func toggleGoal(_ goal: LearningGoal) {
        var goals = preferences.selectedGoals
        if goals.contains(goal) {
            goals.remove(goal)
        } else {
            goals.insert(goal)
        }
        preferences.selectedGoals = goals
        haptics(.selection)
    }

    func selectLevel(_ level: VocabularyLevel) {
        guard preferences.selectedLevel != level else { return }
        preferences.selectedLevel = level
        haptics(.selection)
    }

    func toggleInterest(_ interest: Interest) {
        var interests = preferences.selectedInterests
        if interests.contains(interest) {
            interests.remove(interest)
        } else {
            interests.insert(interest)
        }
        preferences.selectedInterests = interests
        haptics(.selection)
    }

    // MARK: Navigation

    func advance() {
        guard let next = step.next else { return }
        isMovingForward = true
        step = next
    }

    func goBack() {
        guard let previous = step.previous else { return }
        isMovingForward = false
        step = previous
    }

    /// Marks onboarding as done; ``RootView`` reacts by showing the feed.
    func finish() {
        preferences.hasCompletedOnboarding = true
    }

    func celebrateCompletion() {
        haptics(.onboardingComplete)
    }

    /// One-line summary of the user's choices for the completion screen.
    var personalizationSummary: String {
        let level = selectedLevel?.title.lowercased() ?? "intermediate"
        let count = selectedInterests.count
        switch count {
        case 0:
            return "Starting at \(level) level, with a broad mix of topics."
        case 1:
            let topic = selectedInterests.first?.title ?? ""
            return "Starting at \(level) level, tuned to \(topic.lowercased())."
        default:
            return "Starting at \(level) level, tuned to \(count) topics you chose."
        }
    }
}
