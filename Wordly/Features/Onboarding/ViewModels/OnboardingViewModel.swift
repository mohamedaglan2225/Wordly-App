import Foundation
import Observation

/// The steps of the onboarding flow, in order.
///
/// Backed by string raw values because the current step is persisted: an index
/// would silently repoint at a different screen the moment a step is added or
/// removed, whereas an unrecognised name simply fails to decode and falls back
/// to Welcome.
enum OnboardingStep: String, CaseIterable, Identifiable {
    case welcome
    case level
    case interests
    case completion

    var id: String { rawValue }

    /// Index within the step-dot indicator, or `nil` for the screens that sit
    /// outside it (welcome and completion).
    var progressDotIndex: Int? {
        switch self {
        case .level: 0
        case .interests: 1
        case .welcome, .completion: nil
        }
    }

    /// Number of dots shown by the question screens.
    static let questionCount = allCases.compactMap(\.progressDotIndex).count

    var previous: OnboardingStep? {
        guard let index = Self.allCases.firstIndex(of: self), index > 0 else { return nil }
        return Self.allCases[index - 1]
    }

    var next: OnboardingStep? {
        guard let index = Self.allCases.firstIndex(of: self),
              index + 1 < Self.allCases.count
        else { return nil }
        return Self.allCases[index + 1]
    }
}

/// Owns onboarding navigation and selection state.
///
/// Selections *and* the current step are written straight through to
/// ``UserPreferences``, so stepping backwards — or being interrupted entirely —
/// never loses either.
@Observable
final class OnboardingViewModel {

    private(set) var step: OnboardingStep {
        didSet { preferences.onboardingStep = step }
    }

    /// Direction of the last navigation, used to pick the transition edge.
    private(set) var isMovingForward = true

    @ObservationIgnored private let preferences: UserPreferences
    @ObservationIgnored private let haptics: HapticsClient

    init(preferences: UserPreferences, haptics: HapticsClient) {
        self.preferences = preferences
        self.haptics = haptics
        // An unrecognised or absent stored step resumes at Welcome.
        self.step = preferences.onboardingStep ?? .welcome
    }

    // MARK: Selections

    var selectedLevel: VocabularyLevel? { preferences.selectedLevel }
    var selectedInterests: Set<Interest> { preferences.selectedInterests }

    var canContinueFromLevel: Bool { selectedLevel != nil }
    var hasSelectedInterests: Bool { !selectedInterests.isEmpty }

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
        haptics(.navigation)
    }

    func goBack() {
        guard let previous = step.previous else { return }
        isMovingForward = false
        step = previous
        haptics(.navigation)
    }

    /// Marks onboarding as done; ``RootView`` reacts by showing the feed.
    func finish() {
        haptics(.navigation)
        // The stored step is only meaningful mid-flow; clearing it keeps a
        // stale value from being restored if onboarding is ever reset.
        preferences.onboardingStep = nil
        preferences.hasCompletedOnboarding = true
    }

    func celebrateCompletion() {
        haptics(.onboardingComplete)
    }

    /// One-line summary of the user's choices for the completion screen.
    ///
    /// Describes only what actually happens: the level and topics reorder the
    /// feed, they do not filter it.
    var personalizationSummary: String {
        let level = selectedLevel?.title.lowercased() ?? "intermediate"
        switch selectedInterests.count {
        case 0:
            return "We'll lead with \(level) words, across a broad mix of topics."
        case 1:
            let topic = selectedInterests.first?.title.lowercased() ?? ""
            return "We'll lead with \(level) words, starting with \(topic)."
        case let count:
            return "We'll lead with \(level) words, starting with the \(count) topics you chose."
        }
    }
}
