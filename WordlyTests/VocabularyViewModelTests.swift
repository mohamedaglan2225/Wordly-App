import XCTest
@testable import Wordly

/// Covers feed loading states, page progression and the interactions that
/// write through to persistence.
final class VocabularyViewModelTests: XCTestCase {

    private var defaults: UserDefaults!
    private var suiteName: String!
    private var preferences: UserPreferences!
    private var progressStore: LearningProgressStore!

    override func setUpWithError() throws {
        suiteName = "com.wordly.tests.\(UUID().uuidString)"
        defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        preferences = UserPreferences(defaults: defaults)
        progressStore = try LearningProgressStore.inMemory()
    }

    override func tearDownWithError() throws {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        preferences = nil
        progressStore = nil
    }

    /// Defaults to the three preview words when no repository is supplied.
    private func makeViewModel(repository: VocabularyRepository? = nil) -> VocabularyViewModel {
        VocabularyViewModel(
            repository: repository
                ?? StubVocabularyRepository(result: .success(VocabularyWord.previewSamples)),
            progressStore: progressStore,
            preferences: preferences,
            haptics: .noop,
            speaker: PronunciationSpeaker()
        )
    }

    // MARK: Load states

    func testSuccessfulLoadEntersTheLoadedStateOnTheFirstWord() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        XCTAssertEqual(viewModel.state, .loaded)
        XCTAssertEqual(viewModel.words.count, 3)
        XCTAssertEqual(viewModel.visibleWordID, "ephemeral")
        XCTAssertEqual(viewModel.currentIndex, 0)
    }

    func testEmptyResultEntersTheEmptyState() async {
        let viewModel = makeViewModel(repository: StubVocabularyRepository(result: .success([])))
        await viewModel.load()

        XCTAssertEqual(viewModel.state, .empty)
        XCTAssertTrue(viewModel.words.isEmpty)
    }

    func testFailureEntersTheErrorStateAndRetrySucceeds() async {
        let viewModel = makeViewModel(
            repository: StubVocabularyRepository(result: .failure(VocabularyRepositoryError.simulated))
        )
        await viewModel.load()
        XCTAssertEqual(viewModel.state, .failed)
        XCTAssertTrue(viewModel.words.isEmpty)

        let recovering = makeViewModel()
        await recovering.retry()
        XCTAssertEqual(recovering.state, .loaded)
    }

    // MARK: Paging

    func testAdvancingMovesThroughTheSetAndWrapsAtTheEnd() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.advanceToNextWord()
        XCTAssertEqual(viewModel.currentIndex, 1)
        XCTAssertEqual(viewModel.currentWord?.id, "sonder")

        viewModel.advanceToNextWord()
        XCTAssertEqual(viewModel.currentIndex, 2)

        viewModel.advanceToNextWord()
        XCTAssertEqual(viewModel.currentIndex, 0, "The set wraps rather than running off the end")
    }

    func testProgressTextNamesTheDailySetRatherThanShowingBareNumbers() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        XCTAssertEqual(viewModel.progressText, "Today · 1 of 3")
        viewModel.advanceToNextWord()
        XCTAssertEqual(viewModel.progressText, "Today · 2 of 3")
        XCTAssertEqual(viewModel.progressFraction, 2.0 / 3.0, accuracy: 0.0001)
    }

    func testAnUnknownVisibleIdCannotProduceAnInvalidIndex() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.visibleWordID = "not-in-the-set"

        XCTAssertEqual(viewModel.currentIndex, 0, "An unknown id falls back to the first page")
        XCTAssertNotNil(viewModel.currentWord)
        XCTAssertEqual(viewModel.progressText, "Today · 1 of 3")
    }

    func testAdvancingOnAnEmptySetIsANoOp() async {
        let viewModel = makeViewModel(repository: StubVocabularyRepository(result: .success([])))
        await viewModel.load()

        viewModel.advanceToNextWord()

        XCTAssertNil(viewModel.currentWord)
        XCTAssertEqual(viewModel.progressText, "Today")
        XCTAssertEqual(viewModel.progressFraction, 0)
    }

    // MARK: Restoring the last viewed word

    func testTheLastViewedWordIsRestoredOnRelaunch() async {
        let first = makeViewModel()
        await first.load()
        first.visibleWordID = "counterintuitive"
        first.handleVisibleWordChange(to: "counterintuitive")

        let relaunched = makeViewModel()
        await relaunched.load()

        XCTAssertEqual(relaunched.visibleWordID, "counterintuitive")
        XCTAssertEqual(relaunched.currentIndex, 2)
    }

    func testAStaleLastViewedWordFallsBackToTheFirstWord() async {
        preferences.lastViewedWordID = "a-word-that-no-longer-exists"

        let viewModel = makeViewModel()
        await viewModel.load()

        XCTAssertEqual(viewModel.visibleWordID, "ephemeral")
    }

    // MARK: Swipe tutorial

    func testTheSwipeHintDisappearsPermanentlyAfterTheFirstSwipe() async {
        let viewModel = makeViewModel()
        await viewModel.load()
        XCTAssertTrue(viewModel.showsSwipeHint)

        viewModel.handleVisibleWordChange(to: "sonder")
        XCTAssertTrue(preferences.hasCompletedSwipeTutorial)

        let relaunched = makeViewModel()
        await relaunched.load()
        XCTAssertFalse(relaunched.showsSwipeHint, "The hint is first-use only")
    }

    func testRestoringTheScrollPositionDoesNotCountAsASwipe() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        // load() restores the position, which must not retire the hint.
        viewModel.handleVisibleWordChange(to: viewModel.visibleWordID)

        XCTAssertFalse(preferences.hasCompletedSwipeTutorial)
        XCTAssertTrue(viewModel.showsSwipeHint)
    }

    // MARK: Reveal

    func testRevealIsPerWordAndIdempotent() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        XCTAssertFalse(viewModel.isRevealed("ephemeral"))
        viewModel.reveal("ephemeral")
        viewModel.reveal("ephemeral")

        XCTAssertTrue(viewModel.isRevealed("ephemeral"))
        XCTAssertFalse(viewModel.isRevealed("sonder"), "Revealing one word does not reveal the rest")
    }

    // MARK: Bookmarking and assessment

    func testBookmarkingPersistsAndShowsAToast() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")

        XCTAssertTrue(viewModel.isSaved("ephemeral"))
        XCTAssertTrue(viewModel.isCurrentWordSaved)
        XCTAssertEqual(viewModel.toast.message, "Saved to your collection")

        viewModel.toggleSaved("ephemeral")
        XCTAssertFalse(viewModel.isSaved("ephemeral"))
        XCTAssertEqual(viewModel.toast.message, "Removed from your collection")
    }

    func testRapidBookmarkTapsLeaveASingleToast() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")
        viewModel.toggleSaved("ephemeral")
        viewModel.toggleSaved("ephemeral")

        XCTAssertEqual(viewModel.toast.message, "Saved to your collection", "Toasts replace, never stack")
    }

    func testAssessmentsAreRecordedAgainstTheRightWord() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.recordAssessment(.knewIt, for: "ephemeral")
        viewModel.recordAssessment(.stillLearning, for: "sonder")

        XCTAssertEqual(viewModel.status(for: "ephemeral"), .knewIt)
        XCTAssertEqual(viewModel.status(for: "sonder"), .stillLearning)
        XCTAssertFalse(viewModel.isSaved("ephemeral"))
    }

    func testSaveForLaterAssessmentAlsoBookmarksAndToasts() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.recordAssessment(.savedForLater, for: "sonder")

        XCTAssertEqual(viewModel.status(for: "sonder"), .savedForLater)
        XCTAssertTrue(viewModel.isSaved("sonder"))
        XCTAssertEqual(viewModel.toast.message, "Saved to your collection")
    }

    // MARK: Atmosphere

    func testTheAtmosphereFollowsTheVisibleWord() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        XCTAssertEqual(viewModel.currentTheme, .warm)
        viewModel.advanceToNextWord()
        XCTAssertEqual(viewModel.currentTheme, .violet)
    }
}
