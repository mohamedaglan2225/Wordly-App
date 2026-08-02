import XCTest
@testable import Wordly

/// Covers feed loading states, page progression, session-stable ordering, and
/// the interactions that write through to persistence.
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
    private func makeViewModel(
        repository: VocabularyRepository? = nil,
        store: (any LearningProgressStoring)? = nil
    ) -> VocabularyViewModel {
        VocabularyViewModel(
            repository: repository
                ?? StubVocabularyRepository(result: .success(VocabularyWord.previewSamples)),
            progressStore: store ?? progressStore,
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

    // MARK: Personalization is applied at load

    func testTheFeedIsOrderedByTheOnboardingAnswersOnLoad() async {
        preferences.selectedLevel = .advanced
        preferences.selectedInterests = [.psychology]

        let viewModel = makeViewModel()
        await viewModel.load()

        // "sonder" is the advanced Psychology word among the preview samples.
        XCTAssertEqual(viewModel.words.first?.id, "sonder")
        XCTAssertEqual(viewModel.words.count, 3, "Ordering must not drop anything")
    }

    func testNoOnboardingAnswersLeavesTheRepositoryOrderIntact() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        XCTAssertEqual(viewModel.words.map(\.id), VocabularyWord.previewSamples.map(\.id))
    }

    // MARK: Review resurfacing across sessions

    func testAStillLearningWordLeadsTheNextSession() async throws {
        let first = makeViewModel()
        await first.load()
        first.recordAssessment(.stillLearning, for: "counterintuitive")

        let nextSession = makeViewModel()
        await nextSession.load()

        XCTAssertEqual(nextSession.words.first?.id, "counterintuitive")
    }

    func testASavedForLaterWordLeadsTheNextSession() async throws {
        let first = makeViewModel()
        await first.load()
        first.toggleSaved("sonder")

        let nextSession = makeViewModel()
        await nextSession.load()

        XCTAssertEqual(nextSession.words.first?.id, "sonder")
    }

    func testAKnownWordSinksBelowTheRest() async throws {
        let first = makeViewModel()
        await first.load()
        first.recordAssessment(.knewIt, for: "ephemeral")

        let nextSession = makeViewModel()
        await nextSession.load()

        XCTAssertEqual(nextSession.words.last?.id, "ephemeral")
    }

    func testReviewNeedBeatsOnboardingPersonalization() async throws {
        preferences.selectedLevel = .advanced
        preferences.selectedInterests = [.psychology]

        let first = makeViewModel()
        await first.load()
        // A word matching nothing the user chose, but which they struggled with.
        first.recordAssessment(.stillLearning, for: "counterintuitive")

        let nextSession = makeViewModel()
        await nextSession.load()

        XCTAssertEqual(nextSession.words.first?.id, "counterintuitive")
        XCTAssertEqual(nextSession.words[1].id, "sonder", "Personalization still orders everything below the review band")
    }

    func testAssessingDoesNotReorderTheFeedMidSession() async throws {
        let viewModel = makeViewModel()
        await viewModel.load()
        let orderAtLoad = viewModel.words.map(\.id)

        // The last word in the set is exactly the one that would jump to the
        // front if the feed re-ranked eagerly.
        viewModel.recordAssessment(.stillLearning, for: orderAtLoad[2])
        viewModel.toggleSaved(orderAtLoad[1])

        XCTAssertEqual(
            viewModel.words.map(\.id), orderAtLoad,
            "Re-ranking under the user's thumb would move the page they are reading"
        )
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

    func testBookmarkingPersistsAndConfirmsWithReviewWording() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")

        XCTAssertTrue(viewModel.isSaved("ephemeral"))
        XCTAssertTrue(viewModel.isCurrentWordSaved)
        XCTAssertEqual(viewModel.toast.toast?.message, "Saved for review")
        XCTAssertEqual(viewModel.toast.toast?.isError, false)

        viewModel.toggleSaved("ephemeral")
        XCTAssertFalse(viewModel.isSaved("ephemeral"))
        XCTAssertEqual(viewModel.toast.toast?.message, "Removed from review")
    }

    func testNoCopyPromisesACollectionScreenThatDoesNotExist() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")
        let message = try? XCTUnwrap(viewModel.toast.toast?.message)
        XCTAssertFalse(message?.localizedCaseInsensitiveContains("collection") ?? true)
    }

    func testRapidBookmarkTapsLeaveASingleToast() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")
        viewModel.toggleSaved("ephemeral")
        viewModel.toggleSaved("ephemeral")

        XCTAssertEqual(viewModel.toast.toast?.message, "Saved for review", "Toasts replace, never stack")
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
        XCTAssertEqual(viewModel.toast.toast?.message, "Saved for review")
    }

    func testStillLearningTellsTheUserTheWordWillReturn() async {
        let viewModel = makeViewModel()
        await viewModel.load()

        viewModel.recordAssessment(.stillLearning, for: "sonder")

        XCTAssertEqual(viewModel.toast.toast?.message, "We'll bring this one back")
    }

    // MARK: Persistence failures

    func testAFailedBookmarkNeverClaimsToHaveSaved() async {
        let failing = FailingProgressStore()
        let viewModel = makeViewModel(store: failing)
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")

        let toast = viewModel.toast.toast
        XCTAssertEqual(toast?.isError, true, "A failed write must not read as a success")
        XCTAssertEqual(toast?.message, VocabularyViewModel.saveFailureMessage)
        XCTAssertNotEqual(toast?.message, "Saved for review")
        XCTAssertEqual(failing.attemptedWrites, ["ephemeral"])
    }

    func testAFailedBookmarkLeavesTheVisibleStateMatchingTheStore() async {
        let viewModel = makeViewModel(store: FailingProgressStore())
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")

        XCTAssertFalse(viewModel.isSaved("ephemeral"), "The bookmark must not look on when nothing was stored")
        XCTAssertFalse(viewModel.isCurrentWordSaved)
    }

    func testAFailedAssessmentReportsTheFailureAndChangesNoStatus() async {
        let viewModel = makeViewModel(store: FailingProgressStore())
        await viewModel.load()

        viewModel.recordAssessment(.knewIt, for: "ephemeral")

        XCTAssertEqual(viewModel.status(for: "ephemeral"), .unknown)
        XCTAssertEqual(viewModel.toast.toast?.isError, true)
        XCTAssertEqual(viewModel.toast.toast?.message, VocabularyViewModel.saveFailureMessage)
    }

    func testAFailedWriteDoesNotBringDownTheFeed() async {
        let viewModel = makeViewModel(store: FailingProgressStore())
        await viewModel.load()

        viewModel.toggleSaved("ephemeral")
        viewModel.recordAssessment(.stillLearning, for: "sonder")
        viewModel.toggleSaved("sonder")

        XCTAssertEqual(viewModel.state, .loaded, "A recoverable persistence failure must not take the feed down")
        XCTAssertEqual(viewModel.words.count, 3)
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
