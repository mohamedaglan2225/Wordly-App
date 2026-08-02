import XCTest

/// End-to-end coverage of the first-launch onboarding flow.
final class OnboardingUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-WordlyResetState", "-WordlyUITesting"]
    }

    override func tearDown() {
        app = nil
    }

    func testFirstInstallLaunchesIntoOnboarding() {
        app.launch()

        let getStarted = app.buttons["onboarding.welcome.getStarted"]
        XCTAssertTrue(getStarted.waitForExistence(timeout: 10), "A fresh install must start at the welcome screen")
        XCTAssertFalse(app.buttons["vocabulary.reveal"].firstMatch.exists, "The feed must not be reachable before onboarding")
    }

    func testCompletingOnboardingReachesTheVocabularyFeed() {
        app.launch()
        app.completeOnboarding()

        XCTAssertTrue(
            app.buttons["vocabulary.reveal"].firstMatch.waitForExistence(timeout: 10),
            "Finishing onboarding lands on the first word"
        )
        XCTAssertTrue(app.staticTexts["vocabulary.progressLabel"].exists)
    }

    func testTheFlowGoesStraightFromWelcomeToTheLevelStep() {
        app.launch()
        app.buttons["onboarding.welcome.getStarted"].tapWhenReady()

        XCTAssertTrue(
            app.buttons["onboarding.level.intermediate"].waitForExistence(timeout: 5),
            "Level is the first question now that the goals step has gone"
        )
        XCTAssertFalse(app.buttons["onboarding.goal.career"].exists, "The goals step must be gone, not hidden")
    }

    func testContinueIsDisabledUntilALevelIsSelected() {
        app.launch()
        app.buttons["onboarding.welcome.getStarted"].tapWhenReady()

        let continueButton = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))
        XCTAssertFalse(continueButton.isEnabled, "Continue starts disabled on the level step")

        app.buttons["onboarding.level.intermediate"].tapWhenReady()
        XCTAssertTrue(continueButton.isEnabled)
    }

    func testInterestsOfferASecondaryActionUntilSomethingIsSelected() {
        app.launch()
        app.advanceToInterestsStep()

        let skip = app.buttons["onboarding.interests.continueWithout"]
        XCTAssertTrue(skip.waitForExistence(timeout: 5), "Skipping is a low-emphasis secondary action")
        XCTAssertFalse(app.buttons["onboarding.continue"].exists)

        app.buttons["onboarding.interest.science"].tapWhenReady()
        XCTAssertTrue(app.buttons["onboarding.continue"].waitForExistence(timeout: 5))
        XCTAssertFalse(skip.exists, "Selecting an interest promotes the primary Continue button")
    }

    func testSelectionsAreKeptWhenNavigatingBack() {
        app.launch()
        app.buttons["onboarding.welcome.getStarted"].tapWhenReady()

        let level = app.buttons["onboarding.level.advanced"]
        level.tapWhenReady()
        app.buttons["onboarding.continue"].tapWhenReady()

        app.buttons["onboarding.back"].tapWhenReady()

        let restored = app.buttons["onboarding.level.advanced"]
        XCTAssertTrue(restored.waitForExistence(timeout: 5))
        XCTAssertTrue(restored.isSelected, "Going back must not clear the earlier selection")
    }

    // MARK: Relaunching mid-flow

    func testRelaunchingOnTheLevelStepResumesThere() {
        app.launch()
        app.advanceToLevelStep()
        XCTAssertTrue(app.buttons["onboarding.level.beginner"].waitForExistence(timeout: 5))

        let relaunched = app.relaunchPreservingState()

        XCTAssertTrue(
            relaunched.buttons["onboarding.level.beginner"].waitForExistence(timeout: 10),
            "Force-quitting on the level step must resume there, not at Welcome"
        )
        XCTAssertFalse(relaunched.buttons["onboarding.welcome.getStarted"].exists)
    }

    func testRelaunchingOnTheInterestsStepResumesThereWithSelectionsIntact() {
        app.launch()
        app.advanceToInterestsStep()
        app.buttons["onboarding.interest.science"].tapWhenReady()

        let relaunched = app.relaunchPreservingState()

        let chip = relaunched.buttons["onboarding.interest.science"]
        XCTAssertTrue(chip.waitForExistence(timeout: 10), "Force-quitting on the interests step must resume there")
        XCTAssertTrue(chip.isSelected, "The interest chosen before quitting must still be selected")

        // And the level chosen two screens earlier is still there behind it.
        relaunched.buttons["onboarding.back"].tapWhenReady()
        XCTAssertTrue(relaunched.buttons["onboarding.level.beginner"].waitForExistence(timeout: 5))
        XCTAssertTrue(relaunched.buttons["onboarding.level.beginner"].isSelected)
    }

    func testOnboardingIsNotShownAgainAfterRelaunch() {
        app.launch()
        app.completeOnboarding()
        XCTAssertTrue(app.buttons["vocabulary.reveal"].firstMatch.waitForExistence(timeout: 10))

        let relaunched = app.relaunchPreservingState()

        XCTAssertTrue(relaunched.buttons["vocabulary.reveal"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(relaunched.buttons["onboarding.welcome.getStarted"].exists)
    }
}
