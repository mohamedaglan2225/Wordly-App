import Foundation
@testable import Wordly

/// A progress store whose writes always fail.
///
/// The only practical way to exercise the persistence-failure path: a real
/// SwiftData save cannot be made to fail on demand, and the behaviour that
/// matters — never confirming a save that did not happen — lives above the
/// store, in ``VocabularyViewModel``.
final class FailingProgressStore: LearningProgressStoring {

    /// Records what was attempted, so tests can assert nothing was persisted.
    private(set) var attemptedWrites: [String] = []

    func progress(for wordID: String) -> ProgressSnapshot { .empty }
    func isSaved(_ wordID: String) -> Bool { false }
    func status(for wordID: String) -> LearningStatus { .unknown }
    func reviewSnapshot() -> [String: FeedRanker.Review] { [:] }

    @discardableResult
    func toggleSaved(for wordID: String) throws -> Bool {
        attemptedWrites.append(wordID)
        throw LearningProgressError.writeFailed(underlying: "test double")
    }

    func setStatus(_ status: LearningStatus, for wordID: String) throws {
        attemptedWrites.append(wordID)
        throw LearningProgressError.writeFailed(underlying: "test double")
    }

    func reload() {}
    func reset() {}
}

extension VocabularyWord {
    /// Minimal word for ranking tests, where only id, category and level matter.
    static func stub(
        id: String,
        level: VocabularyLevel = .intermediate,
        category: String = "Science",
        atmosphere: AtmosphereTheme = .violet
    ) -> VocabularyWord {
        VocabularyWord(
            id: id,
            word: id.capitalized,
            phonetic: "/\(id)/",
            partOfSpeech: "noun",
            definition: "Definition of \(id).",
            example: "An example using \(id).",
            category: category,
            level: level,
            atmosphere: atmosphere
        )
    }
}
