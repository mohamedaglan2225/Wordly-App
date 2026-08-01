import Foundation
import Observation
import OSLog
import SwiftData

/// Reads and writes ``WordProgress`` records.
///
/// Wrapping `ModelContext` here keeps SwiftData out of the views and gives the
/// view model a small, testable API. An in-memory `ModelContainer` makes the
/// whole store usable from unit tests without touching the device store.
@Observable
final class LearningProgressStore {

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let logger = Logger(subsystem: "com.wordly.app", category: "LearningProgress")

    /// Cache of the persisted records, keyed by word id. Kept in sync on every
    /// mutation so views can read status without a fetch per row.
    private(set) var progressByWordID: [String: ProgressSnapshot] = [:]

    /// Value-type view of a persisted record, so SwiftUI never holds a model object.
    struct ProgressSnapshot: Equatable, Sendable {
        var status: LearningStatus
        var isSaved: Bool

        static let empty = ProgressSnapshot(status: .unknown, isSaved: false)
    }

    init(context: ModelContext) {
        self.context = context
        reload()
    }

    // MARK: Reading

    /// Progress for a word, or an empty snapshot if it has never been touched.
    func progress(for wordID: String) -> ProgressSnapshot {
        progressByWordID[wordID] ?? .empty
    }

    func isSaved(_ wordID: String) -> Bool {
        progress(for: wordID).isSaved
    }

    func status(for wordID: String) -> LearningStatus {
        progress(for: wordID).status
    }

    /// Re-reads all records from the store.
    func reload() {
        do {
            let records = try context.fetch(FetchDescriptor<WordProgress>())
            progressByWordID = Dictionary(
                records.map { ($0.wordID, ProgressSnapshot(status: $0.status, isSaved: $0.isSaved)) },
                uniquingKeysWith: { _, latest in latest }
            )
        } catch {
            logger.error("Failed to load word progress: \(error.localizedDescription, privacy: .public)")
            progressByWordID = [:]
        }
    }

    // MARK: Writing

    /// Toggles the bookmark for a word and returns the new saved state.
    @discardableResult
    func toggleSaved(for wordID: String) -> Bool {
        let newValue = !isSaved(wordID)
        update(wordID) { record in
            record.isSaved = newValue
            // Bookmarking a word the user has not assessed records intent.
            if newValue, record.status == .unknown {
                record.status = .savedForLater
            }
        }
        return newValue
    }

    /// Records a self-assessment.
    func setStatus(_ status: LearningStatus, for wordID: String) {
        update(wordID) { record in
            record.status = status
            if status == .savedForLater {
                record.isSaved = true
            }
        }
    }

    /// Removes every record. Used by the UI test reset launch argument.
    func reset() {
        do {
            try context.delete(model: WordProgress.self)
            try context.save()
        } catch {
            logger.error("Failed to reset word progress: \(error.localizedDescription, privacy: .public)")
        }
        reload()
    }

    // MARK: Private

    /// Fetches the existing record for `wordID` or inserts a new one, applies
    /// `mutation`, saves, and refreshes the cache. Fetching first is what
    /// guarantees a single record per word.
    private func update(_ wordID: String, _ mutation: (WordProgress) -> Void) {
        do {
            let record = try existingRecord(for: wordID) ?? {
                let created = WordProgress(wordID: wordID)
                context.insert(created)
                return created
            }()

            mutation(record)
            record.updatedAt = .now
            try context.save()
            progressByWordID[wordID] = ProgressSnapshot(status: record.status, isSaved: record.isSaved)
        } catch {
            logger.error("Failed to update progress for \(wordID, privacy: .public): \(error.localizedDescription, privacy: .public)")
        }
    }

    private func existingRecord(for wordID: String) throws -> WordProgress? {
        var descriptor = FetchDescriptor<WordProgress>(
            predicate: #Predicate { $0.wordID == wordID }
        )
        descriptor.fetchLimit = 1
        return try context.fetch(descriptor).first
    }
}

extension LearningProgressStore {
    /// An in-memory store, for previews and unit tests.
    static func inMemory() throws -> LearningProgressStore {
        let container = try ModelContainer(
            for: WordProgress.self,
            configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        return LearningProgressStore(context: ModelContext(container))
    }
}
