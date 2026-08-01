import XCTest
@testable import Wordly

/// Covers onboarding selection rules, navigation and persistence.
final class OnboardingTests: XCTestCase {

    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUpWithError() throws {
        suiteName = "com.wordly.tests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
    }

    private func makeViewModel() -> OnboardingViewModel {
        OnboardingViewModel(preferences: UserPreferences(defaults: defaults), haptics: .noop)
    }

    // MARK: Goals — multiple selection

    func testGoalsSupportMultipleSelectionAndToggleOff() {
        let viewModel = makeViewModel()
        XCTAssertFalse(viewModel.canContinueFromGoals, "Continue is disabled until a goal is chosen")

        viewModel.toggleGoal(.career)
        viewModel.toggleGoal(.readingWriting)
        XCTAssertEqual(viewModel.selectedGoals, [.career, .readingWriting])
        XCTAssertTrue(viewModel.canContinueFromGoals)

        viewModel.toggleGoal(.career)
        XCTAssertEqual(viewModel.selectedGoals, [.readingWriting])

        viewModel.toggleGoal(.readingWriting)
        XCTAssertTrue(viewModel.selectedGoals.isEmpty)
        XCTAssertFalse(viewModel.canContinueFromGoals, "Continue disables again once nothing is selected")
    }

    // MARK: Level — single selection

    func testLevelIsSingleSelection() {
        let viewModel = makeViewModel()
        XCTAssertFalse(viewModel.canContinueFromLevel)

        viewModel.selectLevel(.beginner)
        XCTAssertEqual(viewModel.selectedLevel, .beginner)

        viewModel.selectLevel(.advanced)
        XCTAssertEqual(viewModel.selectedLevel, .advanced, "Selecting a second level replaces the first")
        XCTAssertTrue(viewModel.canContinueFromLevel)
    }

    // MARK: Interests — optional

    func testInterestsAreOptionalAndToggle() {
        let viewModel = makeViewModel()
        XCTAssertFalse(viewModel.hasSelectedInterests)

        viewModel.toggleInterest(.technology)
        viewModel.toggleInterest(.philosophy)
        XCTAssertEqual(viewModel.selectedInterests, [.technology, .philosophy])
        XCTAssertTrue(viewModel.hasSelectedInterests)

        viewModel.toggleInterest(.technology)
        XCTAssertEqual(viewModel.selectedInterests, [.philosophy])
    }

    // MARK: Navigation

    func testFlowAdvancesAndRewindsWithoutRunningOffEitherEnd() {
        let viewModel = makeViewModel()
        XCTAssertEqual(viewModel.step, .welcome)

        viewModel.goBack()
        XCTAssertEqual(viewModel.step, .welcome, "Welcome is the first step; back is a no-op")

        for expected in [OnboardingStep.goals, .level, .interests, .completion] {
            viewModel.advance()
            XCTAssertEqual(viewModel.step, expected)
        }

        viewModel.advance()
        XCTAssertEqual(viewModel.step, .completion, "Completion is the last step; advance is a no-op")

        viewModel.goBack()
        XCTAssertEqual(viewModel.step, .interests)
        XCTAssertFalse(viewModel.isMovingForward, "Direction drives the screen transition edge")
    }

    func testSelectionsSurviveNavigatingBackwards() {
        let viewModel = makeViewModel()

        viewModel.advance()
        viewModel.toggleGoal(.personalDevelopment)
        viewModel.advance()
        viewModel.selectLevel(.intermediate)
        viewModel.advance()
        viewModel.toggleInterest(.science)

        viewModel.goBack()
        viewModel.goBack()

        XCTAssertEqual(viewModel.selectedGoals, [.personalDevelopment])
        XCTAssertEqual(viewModel.selectedLevel, .intermediate)
        XCTAssertEqual(viewModel.selectedInterests, [.science])
    }

    // MARK: Persistence

    func testFinishingOnboardingPersistsAcrossAFreshPreferencesInstance() {
        let viewModel = makeViewModel()
        viewModel.toggleGoal(.career)
        viewModel.selectLevel(.advanced)
        viewModel.toggleInterest(.business)
        viewModel.finish()

        // A new instance stands in for the next app launch.
        let relaunched = UserPreferences(defaults: defaults)
        XCTAssertTrue(relaunched.hasCompletedOnboarding)
        XCTAssertEqual(relaunched.selectedGoals, [.career])
        XCTAssertEqual(relaunched.selectedLevel, .advanced)
        XCTAssertEqual(relaunched.selectedInterests, [.business])
    }

    func testOnboardingIsNotCompleteOnAFirstInstall() {
        XCTAssertFalse(UserPreferences(defaults: defaults).hasCompletedOnboarding)
    }

    func testResetClearsEveryStoredPreference() {
        let preferences = UserPreferences(defaults: defaults)
        preferences.hasCompletedOnboarding = true
        preferences.selectedLevel = .beginner
        preferences.selectedInterests = [.lifestyle]
        preferences.lastViewedWordID = "sonder"
        preferences.hasCompletedSwipeTutorial = true

        preferences.reset()

        XCTAssertFalse(preferences.hasCompletedOnboarding)
        XCTAssertNil(preferences.selectedLevel)
        XCTAssertTrue(preferences.selectedInterests.isEmpty)
        XCTAssertNil(preferences.lastViewedWordID)
        XCTAssertFalse(preferences.hasCompletedSwipeTutorial)
    }

    // MARK: Summary copy

    func testPersonalizationSummaryReflectsTheChosenLevelAndTopicCount() {
        let viewModel = makeViewModel()
        viewModel.selectLevel(.advanced)

        XCTAssertTrue(viewModel.personalizationSummary.contains("advanced"))
        XCTAssertTrue(viewModel.personalizationSummary.contains("broad mix"))

        viewModel.toggleInterest(.psychology)
        XCTAssertTrue(viewModel.personalizationSummary.contains("psychology"))

        viewModel.toggleInterest(.economics)
        XCTAssertTrue(viewModel.personalizationSummary.contains("2 topics"))
    }
}
