import SwiftData
import XCTest
@testable import Wordly

/// Covers the SwiftData-backed learning progress store.
final class LearningProgressStoreTests: XCTestCase {

    private var container: ModelContainer!
    private var store: LearningProgressStore!

    override func setUpWithError() throws {
        container = try ModelContainer(
            for: WordProgress.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        store = LearningProgressStore(context: ModelContext(container))
    }

    override func tearDown() {
        store = nil
        container = nil
    }

    // MARK: Bookmarks

    func testTogglingSavedFlipsAndReportsTheNewState() throws {
        XCTAssertFalse(store.isSaved("ephemeral"))

        XCTAssertTrue(try store.toggleSaved(for: "ephemeral"))
        XCTAssertTrue(store.isSaved("ephemeral"))

        XCTAssertFalse(try store.toggleSaved(for: "ephemeral"))
        XCTAssertFalse(store.isSaved("ephemeral"))
    }

    func testSavedWordsSurviveARestartOfTheStore() throws {
        try store.toggleSaved(for: "sonder")
        try store.setStatus(.knewIt, for: "liminal")

        // A second store over the same container stands in for a relaunch.
        let relaunched = LearningProgressStore(context: ModelContext(container))

        XCTAssertTrue(relaunched.isSaved("sonder"))
        XCTAssertEqual(relaunched.status(for: "liminal"), .knewIt)
        XCTAssertFalse(relaunched.isSaved("liminal"))
    }

    func testBookmarkingAnUnassessedWordRecordsItAsSavedForLater() throws {
        try store.toggleSaved(for: "pellucid")
        XCTAssertEqual(store.status(for: "pellucid"), .savedForLater)
    }

    func testBookmarkingDoesNotOverwriteAnExistingAssessment() throws {
        try store.setStatus(.knewIt, for: "laconic")
        try store.toggleSaved(for: "laconic")

        XCTAssertEqual(store.status(for: "laconic"), .knewIt, "An explicit assessment wins")
        XCTAssertTrue(store.isSaved("laconic"))
    }

    // MARK: Status

    func testStatusChangesAreRecorded() throws {
        XCTAssertEqual(store.status(for: "sonder"), .unknown)

        try store.setStatus(.stillLearning, for: "sonder")
        XCTAssertEqual(store.status(for: "sonder"), .stillLearning)

        try store.setStatus(.knewIt, for: "sonder")
        XCTAssertEqual(store.status(for: "sonder"), .knewIt)
    }

    func testSavingForLaterAlsoBookmarksTheWord() throws {
        try store.setStatus(.savedForLater, for: "amber-word")
        XCTAssertTrue(store.isSaved("amber-word"))
    }

    // MARK: Review snapshot

    func testTheReviewSnapshotCarriesStatusAndRecency() throws {
        let before = Date.now

        try store.setStatus(.stillLearning, for: "sonder")
        try store.toggleSaved(for: "liminal")

        let snapshot = store.reviewSnapshot()

        XCTAssertEqual(snapshot["sonder"]?.status, .stillLearning)
        XCTAssertEqual(snapshot["liminal"]?.status, .savedForLater)
        let updated = try XCTUnwrap(snapshot["sonder"]?.updatedAt)
        XCTAssertGreaterThanOrEqual(updated, before, "The ranker needs a real timestamp to order overdue words")
        XCTAssertNil(snapshot["never-touched"])
    }

    func testTheReviewSnapshotSurvivesARestart() throws {
        try store.setStatus(.stillLearning, for: "sonder")

        let relaunched = LearningProgressStore(context: ModelContext(container))

        XCTAssertEqual(relaunched.reviewSnapshot()["sonder"]?.status, .stillLearning)
    }

    func testWritingAgainMovesTheRecencyForward() throws {
        try store.setStatus(.stillLearning, for: "sonder")
        let first = try XCTUnwrap(store.reviewSnapshot()["sonder"]?.updatedAt)

        try store.setStatus(.stillLearning, for: "sonder")
        let second = try XCTUnwrap(store.reviewSnapshot()["sonder"]?.updatedAt)

        XCTAssertGreaterThanOrEqual(second, first)
    }

    // MARK: Duplicates

    func testRepeatedWritesProduceExactlyOneRecordPerWord() throws {
        for _ in 0..<10 {
            try store.toggleSaved(for: "ephemeral")
            try store.setStatus(.stillLearning, for: "ephemeral")
        }

        let records = try ModelContext(container).fetch(FetchDescriptor<WordProgress>())
        let forWord = records.filter { $0.wordID == "ephemeral" }

        XCTAssertEqual(forWord.count, 1, "A word must never accumulate duplicate progress records")
        XCTAssertEqual(records.count, 1)
    }

    func testProgressForAnUntouchedWordIsEmptyRatherThanNil() {
        XCTAssertEqual(store.progress(for: "never-seen"), .empty)
    }

    // MARK: Reset

    func testResetRemovesEveryRecord() throws {
        try store.toggleSaved(for: "a")
        try store.setStatus(.knewIt, for: "b")

        store.reset()

        XCTAssertFalse(store.isSaved("a"))
        XCTAssertEqual(store.status(for: "b"), .unknown)
        XCTAssertTrue(store.reviewSnapshot().isEmpty)
        XCTAssertTrue(try ModelContext(container).fetch(FetchDescriptor<WordProgress>()).isEmpty)
    }
}
