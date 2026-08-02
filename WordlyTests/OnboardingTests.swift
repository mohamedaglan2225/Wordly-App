import XCTest
@testable import Wordly

/// Covers onboarding selection rules, navigation, and the persistence of both
/// the answers and the user's place in the flow.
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

    func testEveryInterestMapsOntoAVocabularyCategory() {
        for interest in Interest.allCases {
            XCTAssertTrue(
                interest.matches(category: interest.category),
                "\(interest) must round-trip through its category name"
            )
        }
    }

    // MARK: Navigation

    func testFlowAdvancesAndRewindsWithoutRunningOffEitherEnd() {
        let viewModel = makeViewModel()
        XCTAssertEqual(viewModel.step, .welcome)

        viewModel.goBack()
        XCTAssertEqual(viewModel.step, .welcome, "Welcome is the first step; back is a no-op")

        for expected in [OnboardingStep.level, .interests, .completion] {
            viewModel.advance()
            XCTAssertEqual(viewModel.step, expected)
        }

        viewModel.advance()
        XCTAssertEqual(viewModel.step, .completion, "Completion is the last step; advance is a no-op")

        viewModel.goBack()
        XCTAssertEqual(viewModel.step, .interests)
        XCTAssertFalse(viewModel.isMovingForward, "Direction drives the screen transition edge")
    }

    func testTheFlowHasExactlyTwoQuestionSteps() {
        XCTAssertEqual(OnboardingStep.questionCount, 2)
        XCTAssertEqual(OnboardingStep.level.progressDotIndex, 0)
        XCTAssertEqual(OnboardingStep.interests.progressDotIndex, 1)
        XCTAssertNil(OnboardingStep.welcome.progressDotIndex)
        XCTAssertNil(OnboardingStep.completion.progressDotIndex)
    }

    func testSelectionsSurviveNavigatingBackwards() {
        let viewModel = makeViewModel()

        viewModel.advance()
        viewModel.selectLevel(.intermediate)
        viewModel.advance()
        viewModel.toggleInterest(.science)

        viewModel.goBack()

        XCTAssertEqual(viewModel.selectedLevel, .intermediate)
        XCTAssertEqual(viewModel.selectedInterests, [.science])
    }

    // MARK: Persistence — answers

    func testFinishingOnboardingPersistsAcrossAFreshPreferencesInstance() {
        let viewModel = makeViewModel()
        viewModel.selectLevel(.advanced)
        viewModel.toggleInterest(.business)
        viewModel.finish()

        // A new instance stands in for the next app launch.
        let relaunched = UserPreferences(defaults: defaults)
        XCTAssertTrue(relaunched.hasCompletedOnboarding)
        XCTAssertEqual(relaunched.selectedLevel, .advanced)
        XCTAssertEqual(relaunched.selectedInterests, [.business])
    }

    func testOnboardingIsNotCompleteOnAFirstInstall() {
        XCTAssertFalse(UserPreferences(defaults: defaults).hasCompletedOnboarding)
    }

    // MARK: Persistence — current step

    func testAFirstInstallStartsAtWelcome() {
        XCTAssertEqual(makeViewModel().step, .welcome)
    }

    func testQuittingOnTheLevelStepResumesThere() {
        let viewModel = makeViewModel()
        viewModel.advance()
        XCTAssertEqual(viewModel.step, .level)

        // A new view model over the same defaults stands in for a relaunch.
        XCTAssertEqual(makeViewModel().step, .level, "Force-quitting mid-flow must not restart onboarding")
    }

    func testQuittingOnTheInterestsStepResumesThereWithSelectionsIntact() {
        let viewModel = makeViewModel()
        viewModel.advance()
        viewModel.selectLevel(.beginner)
        viewModel.advance()
        viewModel.toggleInterest(.lifestyle)
        XCTAssertEqual(viewModel.step, .interests)

        let relaunched = makeViewModel()
        XCTAssertEqual(relaunched.step, .interests)
        XCTAssertEqual(relaunched.selectedLevel, .beginner)
        XCTAssertEqual(relaunched.selectedInterests, [.lifestyle])
    }

    func testSteppingBackwardsIsAlsoPersisted() {
        let viewModel = makeViewModel()
        viewModel.advance()
        viewModel.advance()
        viewModel.goBack()

        XCTAssertEqual(makeViewModel().step, .level)
    }

    func testAnUnrecognisedStoredStepFallsBackToWelcome() {
        // An unrecognised stored step must fall back, not resume onto a screen
        // that does not exist.
        defaults.set("goals", forKey: "onboarding.step")
        XCTAssertEqual(makeViewModel().step, .welcome)

        defaults.set("not-a-step-at-all", forKey: "onboarding.step")
        XCTAssertEqual(makeViewModel().step, .welcome)
    }

    func testFinishingClearsTheStoredStep() {
        let viewModel = makeViewModel()
        viewModel.advance()
        viewModel.finish()

        XCTAssertNil(UserPreferences(defaults: defaults).onboardingStep)
    }

    // MARK: Reset

    func testResetClearsEveryStoredPreference() {
        let preferences = UserPreferences(defaults: defaults)
        preferences.hasCompletedOnboarding = true
        preferences.selectedLevel = .beginner
        preferences.selectedInterests = [.lifestyle]
        preferences.lastViewedWordID = "sonder"
        preferences.hasCompletedSwipeTutorial = true
        preferences.onboardingStep = .interests

        preferences.reset()

        XCTAssertFalse(preferences.hasCompletedOnboarding)
        XCTAssertNil(preferences.selectedLevel)
        XCTAssertTrue(preferences.selectedInterests.isEmpty)
        XCTAssertNil(preferences.lastViewedWordID)
        XCTAssertFalse(preferences.hasCompletedSwipeTutorial)
        XCTAssertNil(preferences.onboardingStep)
    }

    func testResetAlsoClearsTheRetiredGoalsKey() {
        defaults.set(["career"], forKey: "onboarding.goals")

        UserPreferences(defaults: defaults).reset()

        XCTAssertNil(
            defaults.array(forKey: "onboarding.goals"),
            "A key nothing reads any more must not linger in a user's defaults"
        )
    }

    // MARK: Observation scope

    /// `withObservationTracking`'s `onChange` is a `@Sendable` closure, so the
    /// flag it sets has to be reference-typed and outside actor isolation.
    /// Both writer and reader run on the test's own thread, so the unchecked
    /// conformance is sound here.
    private nonisolated final class InvalidationFlag: @unchecked Sendable {
        var didFire = false
    }

    func testUpdatingTheLastViewedWordDoesNotInvalidateOnboardingReaders() {
        let preferences = UserPreferences(defaults: defaults)
        let flag = InvalidationFlag()

        withObservationTracking {
            _ = preferences.hasCompletedOnboarding
        } onChange: {
            flag.didFire = true
        }

        // This write happens on every single swipe of the feed.
        preferences.lastViewedWordID = "sonder"

        XCTAssertFalse(
            flag.didFire,
            "Per-swipe writes must not invalidate views that only read onboarding state"
        )
    }

    func testWritingAPreferenceStillInvalidatesItsOwnReaders() {
        let preferences = UserPreferences(defaults: defaults)
        let flag = InvalidationFlag()

        withObservationTracking {
            _ = preferences.hasCompletedOnboarding
        } onChange: {
            flag.didFire = true
        }

        preferences.hasCompletedOnboarding = true

        XCTAssertTrue(flag.didFire, "Narrowing observation must not switch it off")
    }

    // MARK: Summary copy

    func testPersonalizationSummaryDescribesOrderingRatherThanFiltering() {
        let viewModel = makeViewModel()
        viewModel.selectLevel(.advanced)

        XCTAssertTrue(viewModel.personalizationSummary.contains("advanced"))
        XCTAssertTrue(
            viewModel.personalizationSummary.contains("lead with"),
            "The copy has to promise ordering, because ordering is what actually happens"
        )
        XCTAssertTrue(viewModel.personalizationSummary.contains("broad mix"))

        viewModel.toggleInterest(.psychology)
        XCTAssertTrue(viewModel.personalizationSummary.contains("psychology"))

        viewModel.toggleInterest(.economics)
        XCTAssertTrue(viewModel.personalizationSummary.contains("2 topics"))
    }
}
