import Foundation
import Observation
import OSLog
import SwiftData

/// A failure while writing learning progress.
///
/// Surfaced rather than swallowed so the UI can avoid confirming a save that
/// did not happen.
enum LearningProgressError: LocalizedError {
    case writeFailed(underlying: String)

    var errorDescription: String? {
        switch self {
        case .writeFailed: "Your progress could not be saved."
        }
    }
}

/// Everything the vocabulary feature needs from progress storage.
///
/// A protocol so tests can inject a store whose writes fail.
@MainActor
protocol LearningProgressStoring: AnyObject {
    /// Progress for a word, or an empty snapshot if it has never been touched.
    func progress(for wordID: String) -> ProgressSnapshot
    func isSaved(_ wordID: String) -> Bool
    func status(for wordID: String) -> LearningStatus
    /// Every stored record, for ``FeedRanker``.
    func reviewSnapshot() -> [String: FeedRanker.Review]
    /// Toggles the bookmark and returns the state that was actually persisted.
    @discardableResult
    func toggleSaved(for wordID: String) throws -> Bool
    /// Records a self-assessment.
    func setStatus(_ status: LearningStatus, for wordID: String) throws
    func reload()
    func reset()
}

/// Reads and writes ``WordProgress`` records.
///
/// Wrapping `ModelContext` here keeps SwiftData out of the views and gives the
/// view model a small, testable API. An in-memory `ModelContainer` makes the
/// whole store usable from unit tests without touching the device store.
@Observable
final class LearningProgressStore: LearningProgressStoring {

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let logger = Logger(subsystem: WordlyLog.subsystem, category: "LearningProgress")

    /// Cache of the persisted records, keyed by word id. Kept in sync on every
    /// mutation so views can read status without a fetch per row.
    private(set) var progressByWordID: [String: ProgressSnapshot] = [:]

    init(context: ModelContext) {
        self.context = context
        reload()
    }

    // MARK: Reading

    func progress(for wordID: String) -> ProgressSnapshot {
        progressByWordID[wordID] ?? .empty
    }

    func isSaved(_ wordID: String) -> Bool {
        progress(for: wordID).isSaved
    }

    func status(for wordID: String) -> LearningStatus {
        progress(for: wordID).status
    }

    func reviewSnapshot() -> [String: FeedRanker.Review] {
        progressByWordID.mapValues {
            FeedRanker.Review(status: $0.status, updatedAt: $0.updatedAt)
        }
    }

    /// Re-reads all records from the store.
    func reload() {
        do {
            let records = try context.fetch(FetchDescriptor<WordProgress>())
            progressByWordID = Dictionary(
                records.map {
                    ($0.wordID, ProgressSnapshot(status: $0.status, isSaved: $0.isSaved, updatedAt: $0.updatedAt))
                },
                uniquingKeysWith: { _, latest in latest }
            )
        } catch {
            logger.error("Failed to load word progress: \(error.localizedDescription, privacy: .public)")
            progressByWordID = [:]
        }
    }

    // MARK: Writing

    /// Toggles the bookmark for a word and returns the new saved state.
    ///
    /// Throws if the write did not reach the store, so the caller never
    /// confirms a save that did not happen.
    @discardableResult
    func toggleSaved(for wordID: String) throws -> Bool {
        let newValue = !isSaved(wordID)
        try update(wordID) { record in
            record.isSaved = newValue
            // Bookmarking a word the user has not assessed records intent.
            if newValue, record.status == .unknown {
                record.status = .savedForLater
            }
        }
        return newValue
    }

    /// Records a self-assessment.
    func setStatus(_ status: LearningStatus, for wordID: String) throws {
        try update(wordID) { record in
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
    ///
    /// On failure the in-memory cache is left untouched and the error is
    /// rethrown, so what the user sees keeps matching what is stored.
    private func update(_ wordID: String, _ mutation: (WordProgress) -> Void) throws {
        do {
            let record = try existingRecord(for: wordID) ?? {
                let created = WordProgress(wordID: wordID)
                context.insert(created)
                return created
            }()

            mutation(record)
            record.updatedAt = .now
            try context.save()
            progressByWordID[wordID] = ProgressSnapshot(
                status: record.status,
                isSaved: record.isSaved,
                updatedAt: record.updatedAt
            )
        } catch {
            logger.error("Failed to update progress for \(wordID, privacy: .public): \(error.localizedDescription, privacy: .public)")
            // Drop the half-applied edit so the context does not keep an
            // unsaved change that a later save would silently commit.
            context.rollback()
            throw LearningProgressError.writeFailed(underlying: error.localizedDescription)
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
