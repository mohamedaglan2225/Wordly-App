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

    func testContinueIsDisabledUntilAGoalIsSelected() {
        app.launch()
        app.buttons["onboarding.welcome.getStarted"].tapWhenReady()

        let continueButton = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))
        XCTAssertFalse(continueButton.isEnabled, "Continue starts disabled on the goals step")

        app.buttons["onboarding.goal.career"].tapWhenReady()
        XCTAssertTrue(continueButton.isEnabled)
    }

    func testContinueIsDisabledUntilALevelIsSelected() {
        app.launch()
        app.buttons["onboarding.welcome.getStarted"].tapWhenReady()
        app.buttons["onboarding.goal.daily"].tapWhenReady()
        app.buttons["onboarding.continue"].tapWhenReady()

        let continueButton = app.buttons["onboarding.continue"]
        XCTAssertTrue(continueButton.waitForExistence(timeout: 5))
        XCTAssertFalse(continueButton.isEnabled, "Continue starts disabled on the level step")

        app.buttons["onboarding.level.intermediate"].tapWhenReady()
        XCTAssertTrue(continueButton.isEnabled)
    }

    func testInterestsOfferASecondaryActionUntilSomethingIsSelected() {
        app.launch()
        app.buttons["onboarding.welcome.getStarted"].tapWhenReady()
        app.buttons["onboarding.goal.daily"].tapWhenReady()
        app.buttons["onboarding.continue"].tapWhenReady()
        app.buttons["onboarding.level.beginner"].tapWhenReady()
        app.buttons["onboarding.continue"].tapWhenReady()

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

        let goal = app.buttons["onboarding.goal.reading"]
        goal.tapWhenReady()
        app.buttons["onboarding.continue"].tapWhenReady()

        app.buttons["onboarding.back"].tapWhenReady()

        let restoredGoal = app.buttons["onboarding.goal.reading"]
        XCTAssertTrue(restoredGoal.waitForExistence(timeout: 5))
        XCTAssertTrue(restoredGoal.isSelected, "Going back must not clear the earlier selection")
    }

    func testOnboardingIsNotShownAgainAfterRelaunch() {
        app.launch()
        app.completeOnboarding()
        XCTAssertTrue(app.buttons["vocabulary.reveal"].firstMatch.waitForExistence(timeout: 10))

        // Relaunch without the reset argument so persisted state survives.
        app.terminate()
        let relaunched = XCUIApplication()
        relaunched.launchArguments += ["-WordlyUITesting"]
        relaunched.launch()

        XCTAssertTrue(relaunched.buttons["vocabulary.reveal"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(relaunched.buttons["onboarding.welcome.getStarted"].exists)
    }
}
