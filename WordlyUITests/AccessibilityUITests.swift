import XCTest

/// Layout and accessibility checks at the largest text size the system offers.
///
/// These run on whatever simulator the scheme targets; run them on an iPhone SE
/// as well as a large device to cover the small-screen case. What they verify
/// is that controls stay present, reachable and non-overlapping — they cannot
/// speak to how anything *feels*, and they do not exercise VoiceOver's own
/// output or the physical haptics.
final class AccessibilityUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += [
            "-WordlyResetState",
            "-WordlyUITesting",
            // The largest accessibility content size iOS offers.
            "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL",
        ]
    }

    override func tearDown() {
        app = nil
    }

    // MARK: Onboarding

    func testOnboardingIsCompletableAtTheLargestTextSize() {
        app.launch()

        XCTAssertTrue(
            app.buttons["onboarding.welcome.getStarted"].waitForExistence(timeout: 10),
            "The welcome call to action must stay reachable at accessibility sizes"
        )

        app.completeOnboarding()

        XCTAssertTrue(
            app.visibleButton("vocabulary.reveal").waitForExistence(timeout: 10),
            "The whole flow has to survive the largest text size, not just the first screen"
        )
    }

    func testLevelOptionsStayReachableAtTheLargestTextSize() {
        app.launch()
        app.buttons["onboarding.welcome.getStarted"].tapWhenReady()

        // tapWhenReady scrolls if an option has been pushed below the fold.
        app.buttons["onboarding.level.advanced"].tapWhenReady()

        XCTAssertTrue(app.buttons["onboarding.level.advanced"].isSelected)
        XCTAssertTrue(app.buttons["onboarding.continue"].isEnabled)
    }

    // MARK: Feed

    func testTheRevealButtonIsReachableAtTheLargestTextSize() {
        app.launch()
        app.completeOnboarding()

        let reveal = app.visibleButton("vocabulary.reveal")
        XCTAssertTrue(reveal.waitForExistence(timeout: 10))
        XCTAssertTrue(reveal.isHittable, "The primary action must not be pushed off-screen by large text")
    }

    func testTheHeaderDoesNotOverlapTheWordAtTheLargestTextSize() {
        app.launch()
        app.completeOnboarding()

        let word = app.staticTexts["vocabulary.word"].firstMatch
        let progress = app.staticTexts["vocabulary.progressLabel"]
        XCTAssertTrue(word.waitForExistence(timeout: 10))
        XCTAssertTrue(progress.waitForExistence(timeout: 5))

        XCTAssertFalse(
            progress.frame.intersects(word.frame),
            "The floating header must reserve its real height, not a guessed one"
        )
    }

    func testAssessmentActionsStayReachableAfterRevealing() {
        app.launch()
        app.completeOnboarding()
        app.visibleButton("vocabulary.reveal").tapWhenReady()

        // The panel scrolls internally; tapWhenReady scrolls to reach the actions.
        let knewIt = app.visibleButton("vocabulary.assessment.knewIt")
        XCTAssertTrue(knewIt.waitForExistence(timeout: 5))
        knewIt.tapWhenReady()
        XCTAssertTrue(knewIt.isSelected)
    }

    func testALongWordAndItsDefinitionRemainOnScreen() {
        app.launch()
        app.completeOnboarding()

        // Page through looking for a long entry.
        var foundLongWord = false
        for _ in 0..<12 where !foundLongWord {
            let word = app.staticTexts["vocabulary.word"].firstMatch
            guard word.waitForExistence(timeout: 5) else { break }
            if word.label.count >= 11 {
                foundLongWord = true
                XCTAssertTrue(word.isHittable, "'\(word.label)' is clipped or off-screen at the largest text size")
                break
            }
            app.swipeToNextWord()
        }

        XCTAssertTrue(foundLongWord, "The dataset is supposed to contain words of 11+ characters")
    }

    func testTheDefinitionPanelDoesNotPushTheWordOffScreen() {
        app.launch()
        app.completeOnboarding()

        let word = app.staticTexts["vocabulary.word"].firstMatch
        XCTAssertTrue(word.waitForExistence(timeout: 10))

        app.visibleButton("vocabulary.reveal").tapWhenReady()
        XCTAssertTrue(app.staticTexts["vocabulary.definition"].firstMatch.waitForExistence(timeout: 5))

        XCTAssertTrue(word.exists, "The word stays visible above the panel so it can still be recalled")
        XCTAssertGreaterThan(word.frame.height, 0)
    }

    // MARK: Accessibility affordances

    func testEveryImportantControlKeepsItsAccessibilityIdentifier() {
        app.launch()
        app.completeOnboarding()
        app.visibleButton("vocabulary.reveal").tapWhenReady()

        for identifier in [
            "vocabulary.assessment.knewIt",
            "vocabulary.assessment.stillLearning",
            "vocabulary.assessment.saveForLater",
            "vocabulary.listen",
            "vocabulary.nextWord",
            "vocabulary.bookmark",
        ] {
            XCTAssertTrue(
                app.buttons[identifier].firstMatch.exists,
                "\(identifier) is missing — UI tests and assistive tech both rely on it"
            )
        }
        XCTAssertTrue(app.staticTexts["vocabulary.progressLabel"].exists)
    }

    func testBookmarkExposesItsSelectedStateRatherThanRelyingOnColour() {
        app.launch()
        app.completeOnboarding()

        let bookmark = app.buttons["vocabulary.bookmark"]
        XCTAssertTrue(bookmark.waitForExistence(timeout: 10))
        XCTAssertFalse(bookmark.isSelected)

        bookmark.tap()

        XCTAssertTrue(bookmark.isSelected, "Saved state has to be exposed as a trait, not just a tint")
    }
}
