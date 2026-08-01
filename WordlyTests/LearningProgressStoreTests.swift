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

    func testTogglingSavedFlipsAndReportsTheNewState() {
        XCTAssertFalse(store.isSaved("ephemeral"))

        XCTAssertTrue(store.toggleSaved(for: "ephemeral"))
        XCTAssertTrue(store.isSaved("ephemeral"))

        XCTAssertFalse(store.toggleSaved(for: "ephemeral"))
        XCTAssertFalse(store.isSaved("ephemeral"))
    }

    func testSavedWordsSurviveARestartOfTheStore() throws {
        store.toggleSaved(for: "sonder")
        store.setStatus(.knewIt, for: "liminal")

        // A second store over the same container stands in for a relaunch.
        let relaunched = LearningProgressStore(context: ModelContext(container))

        XCTAssertTrue(relaunched.isSaved("sonder"))
        XCTAssertEqual(relaunched.status(for: "liminal"), .knewIt)
        XCTAssertFalse(relaunched.isSaved("liminal"))
    }

    func testBookmarkingAnUnassessedWordRecordsItAsSavedForLater() {
        store.toggleSaved(for: "pellucid")
        XCTAssertEqual(store.status(for: "pellucid"), .savedForLater)
    }

    func testBookmarkingDoesNotOverwriteAnExistingAssessment() {
        store.setStatus(.knewIt, for: "laconic")
        store.toggleSaved(for: "laconic")

        XCTAssertEqual(store.status(for: "laconic"), .knewIt, "An explicit assessment wins")
        XCTAssertTrue(store.isSaved("laconic"))
    }

    // MARK: Status

    func testStatusChangesAreRecorded() {
        XCTAssertEqual(store.status(for: "sonder"), .unknown)

        store.setStatus(.stillLearning, for: "sonder")
        XCTAssertEqual(store.status(for: "sonder"), .stillLearning)

        store.setStatus(.knewIt, for: "sonder")
        XCTAssertEqual(store.status(for: "sonder"), .knewIt)
    }

    func testSavingForLaterAlsoBookmarksTheWord() {
        store.setStatus(.savedForLater, for: "amber-word")
        XCTAssertTrue(store.isSaved("amber-word"))
    }

    // MARK: Duplicates

    func testRepeatedWritesProduceExactlyOneRecordPerWord() throws {
        for _ in 0..<10 {
            store.toggleSaved(for: "ephemeral")
            store.setStatus(.stillLearning, for: "ephemeral")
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
        store.toggleSaved(for: "a")
        store.setStatus(.knewIt, for: "b")

        store.reset()

        XCTAssertFalse(store.isSaved("a"))
        XCTAssertEqual(store.status(for: "b"), .unknown)
        XCTAssertTrue(try ModelContext(container).fetch(FetchDescriptor<WordProgress>()).isEmpty)
    }
}
