import XCTest

/// End-to-end coverage of the main vocabulary experience.
final class VocabularyFeedUITests: XCTestCase {

    private var app: XCUIApplication!

    override func setUp() {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments += ["-WordlyResetState", "-WordlyUITesting"]
    }

    override func tearDown() {
        app = nil
    }

    /// Starts the app already past onboarding, on the first word.
    private func launchIntoFeed() {
        app.launch()
        app.completeOnboarding()
        XCTAssertTrue(
            app.visibleButton("vocabulary.reveal").waitForExistence(timeout: 10),
            "Expected to land on the vocabulary feed"
        )
    }

    func testRevealingADefinitionShowsThePanelAndItsActions() {
        launchIntoFeed()

        XCTAssertFalse(app.staticTexts["vocabulary.definition"].firstMatch.exists, "The definition starts hidden")

        app.visibleButton("vocabulary.reveal").tapWhenReady()

        XCTAssertTrue(
            app.staticTexts["vocabulary.definition"].firstMatch.waitForExistence(timeout: 5),
            "Revealing shows the definition"
        )
        XCTAssertTrue(app.visibleButton("vocabulary.assessment.knewIt").exists)
        XCTAssertTrue(app.buttons["vocabulary.assessment.stillLearning"].firstMatch.exists)
        XCTAssertTrue(app.buttons["vocabulary.assessment.saveForLater"].firstMatch.exists)
        XCTAssertTrue(app.buttons["vocabulary.listen"].firstMatch.exists)
        XCTAssertTrue(app.visibleButton("vocabulary.nextWord").exists)
    }

    func testSavingAWordShowsAToastAndKeepsTheBookmarkOn() {
        launchIntoFeed()

        let bookmark = app.buttons["vocabulary.bookmark"]
        XCTAssertTrue(bookmark.waitForExistence(timeout: 5))
        XCTAssertFalse(bookmark.isSelected)

        bookmark.tap()

        XCTAssertTrue(
            app.staticTexts["vocabulary.toast"].waitForExistence(timeout: 3),
            "Saving confirms with a toast"
        )
        XCTAssertTrue(bookmark.isSelected)
    }

    func testTheSaveToastDoesNotCoverTheRevealAffordances() {
        launchIntoFeed()

        let revealButton = app.visibleButton("vocabulary.reveal")
        let revealFrame = revealButton.frame

        app.buttons["vocabulary.bookmark"].tapWhenReady()
        let toast = app.staticTexts["vocabulary.toast"]
        XCTAssertTrue(toast.waitForExistence(timeout: 3))

        XCTAssertFalse(
            toast.frame.intersects(revealFrame),
            "The toast must never overlap the reveal prompt or its button"
        )
        XCTAssertTrue(revealButton.isHittable, "The toast must not block touches")
    }

    func testASavedWordSurvivesRelaunch() {
        launchIntoFeed()
        app.buttons["vocabulary.bookmark"].tapWhenReady()
        XCTAssertTrue(app.buttons["vocabulary.bookmark"].isSelected)

        app.terminate()
        let relaunched = XCUIApplication()
        relaunched.launchArguments += ["-WordlyUITesting"]
        relaunched.launch()

        let bookmark = relaunched.buttons["vocabulary.bookmark"]
        XCTAssertTrue(bookmark.waitForExistence(timeout: 10))
        XCTAssertTrue(bookmark.isSelected, "Bookmarks must survive termination")
    }

    func testTheNextWordButtonMovesToTheFollowingWord() {
        launchIntoFeed()

        let progress = app.staticTexts["vocabulary.progressLabel"]
        XCTAssertTrue(progress.waitForExistence(timeout: 5))
        let firstLabel = progress.label

        app.visibleButton("vocabulary.reveal").tapWhenReady()
        app.visibleButton("vocabulary.nextWord").tapWhenReady()

        let changed = NSPredicate(format: "label != %@", firstLabel)
        let expectation = XCTNSPredicateExpectation(predicate: changed, object: progress)
        XCTAssertEqual(
            XCTWaiter().wait(for: [expectation], timeout: 8), .completed,
            "Next word advances the daily progress label"
        )
        XCTAssertTrue(progress.label.contains("2 of"))
    }

    func testSwipingUpMovesToTheNextWordAndRetiresTheHint() {
        launchIntoFeed()

        let hint = app.staticTexts["Swipe up for the next word"]
        XCTAssertTrue(hint.waitForExistence(timeout: 5), "The hint is shown on first use")

        let progress = app.staticTexts["vocabulary.progressLabel"]
        let firstLabel = progress.label

        app.swipeToNextWord()

        let changed = NSPredicate(format: "label != %@", firstLabel)
        let expectation = XCTNSPredicateExpectation(predicate: changed, object: progress)
        XCTAssertEqual(
            XCTWaiter().wait(for: [expectation], timeout: 8), .completed,
            "A vertical swipe pages to the next word"
        )
        XCTAssertFalse(hint.exists, "The hint is removed after the first successful swipe")
    }

    func testTheLastViewedWordIsRestoredOnRelaunch() {
        launchIntoFeed()

        let progress = app.staticTexts["vocabulary.progressLabel"]
        app.swipeToNextWord()

        let advanced = NSPredicate(format: "label CONTAINS %@", "2 of")
        let expectation = XCTNSPredicateExpectation(predicate: advanced, object: progress)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 8), .completed)

        app.terminate()
        let relaunched = XCUIApplication()
        relaunched.launchArguments += ["-WordlyUITesting"]
        relaunched.launch()

        let restored = relaunched.staticTexts["vocabulary.progressLabel"]
        XCTAssertTrue(restored.waitForExistence(timeout: 10))
        XCTAssertTrue(restored.label.contains("2 of"), "The feed reopens on the last viewed word")
    }

    func testAssessingAWordMarksItSelected() {
        launchIntoFeed()
        app.visibleButton("vocabulary.reveal").tapWhenReady()

        let knewIt = app.visibleButton("vocabulary.assessment.knewIt")
        knewIt.tapWhenReady()

        XCTAssertTrue(knewIt.isSelected, "The chosen assessment stays visibly selected")
    }

    func testPronunciationPlaybackSurvivesRapidTaps() {
        launchIntoFeed()
        app.visibleButton("vocabulary.reveal").tapWhenReady()

        let listen = app.buttons["vocabulary.listen"].firstMatch
        XCTAssertTrue(listen.waitForExistence(timeout: 5))

        for _ in 0..<5 {
            listen.tap()
        }

        // The control stays alive and usable: repeated requests are coalesced
        // rather than queued, and a missing voice never takes the app down.
        XCTAssertTrue(listen.isHittable)
        XCTAssertTrue(app.staticTexts["vocabulary.definition"].firstMatch.exists)
    }

    func testTheErrorStateOffersARetry() {
        app.launchArguments += ["-WordlySimulateLoadFailure"]
        app.launch()
        app.completeOnboarding()

        let retry = app.buttons["vocabulary.retry"]
        XCTAssertTrue(retry.waitForExistence(timeout: 10), "A failed load shows a recoverable error state")
        XCTAssertTrue(app.staticTexts["We couldn't load your words"].exists)
    }

    func testTheEmptyStateOffersAReload() {
        app.launchArguments += ["-WordlySimulateEmpty"]
        app.launch()
        app.completeOnboarding()

        XCTAssertTrue(
            app.buttons["vocabulary.reload"].waitForExistence(timeout: 10),
            "An empty set explains itself and offers a reload"
        )
        XCTAssertTrue(app.staticTexts["No words today"].exists)
    }
}
