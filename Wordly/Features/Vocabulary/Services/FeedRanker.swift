import Foundation

/// Decides what order a feed session presents its words in.
///
/// Pure: no SwiftUI, storage, or clock dependencies. Everything arrives as
/// arguments, so the ordering policy is unit-testable on its own.
///
/// Never filters: `rank(_:personalization:review:)` returns every word it was
/// given, reordered. No combination of onboarding answers can empty the feed.
struct FeedRanker {

    /// What the user told us during onboarding.
    struct Personalization: Equatable, Sendable {
        var level: VocabularyLevel?
        var interests: Set<Interest>

        /// No answers given — ranking then depends on review state alone.
        static let none = Personalization(level: nil, interests: [])
    }

    /// A word's saved review state, as far as ordering is concerned.
    struct Review: Equatable, Sendable {
        var status: LearningStatus
        var updatedAt: Date
    }

    /// Review need comes first. `stillLearning` outranks `savedForLater`: not
    /// knowing a word is a stronger signal than asking to see it again.
    private enum ReviewBand: Int {
        case stillLearning = 0
        case savedForLater = 1
        case unassessed = 2
        case knewIt = 3

        init(_ status: LearningStatus?) {
            switch status {
            case .stillLearning: self = .stillLearning
            case .savedForLater: self = .savedForLater
            case .knewIt: self = .knewIt
            case .unknown, nil: self = .unassessed
            }
        }

        /// Only the unassessed band personalizes: an explicit assessment
        /// outranks an onboarding answer.
        var personalizes: Bool { self == .unassessed }
    }

    /// How well a word matches the onboarding answers. Lower sorts earlier.
    private enum MatchBand: Int {
        case levelAndInterest = 0
        case level = 1
        case interest = 2
        case neither = 3

        init(_ word: VocabularyWord, _ personalization: Personalization) {
            let matchesLevel = personalization.level.map { $0 == word.level } ?? false
            let matchesInterest = personalization.interests.covers(category: word.category)

            switch (matchesLevel, matchesInterest) {
            case (true, true): self = .levelAndInterest
            case (true, false): self = .level
            case (false, true): self = .interest
            case (false, false): self = .neither
            }
        }
    }

    /// Returns every word in `words`, reordered for this session.
    ///
    /// Ordering, most significant first:
    /// 1. **Review band** — `stillLearning`, then `savedForLater`, then
    ///    unassessed, then `knewIt`.
    /// 2. **Match band** (unassessed words only) — both level and interest,
    ///    then level, then interest, then neither.
    /// 3. **Least recently touched first** (assessed words only) — the word you
    ///    have not seen for longest is the one most due for review.
    /// 4. **Source order** — the order the repository supplied, as a stable
    ///    final tie-break. `sorted(by:)` is not a stable sort, so this is what
    ///    guarantees a deterministic result.
    func rank(
        _ words: [VocabularyWord],
        personalization: Personalization,
        review: [String: Review]
    ) -> [VocabularyWord] {
        words
            .enumerated()
            .map { (key: sortKey(for: $0.element, at: $0.offset, personalization: personalization, review: review), word: $0.element) }
            .sorted { $0.key < $1.key }
            .map(\.word)
    }

    // MARK: Private

    private func sortKey(
        for word: VocabularyWord,
        at index: Int,
        personalization: Personalization,
        review: [String: Review]
    ) -> SortKey {
        let entry = review[word.id]
        let reviewBand = ReviewBand(entry?.status)

        return SortKey(
            reviewBand: reviewBand.rawValue,
            matchBand: reviewBand.personalizes ? MatchBand(word, personalization).rawValue : 0,
            // Ascending, so the oldest assessment sorts first. Unassessed words
            // all share 0 and fall through to source order.
            lastTouched: reviewBand.personalizes ? 0 : (entry?.updatedAt.timeIntervalSinceReferenceDate ?? 0),
            sourceIndex: index
        )
    }

    private struct SortKey: Comparable {
        let reviewBand: Int
        let matchBand: Int
        let lastTouched: TimeInterval
        let sourceIndex: Int

        static func < (lhs: SortKey, rhs: SortKey) -> Bool {
            if lhs.reviewBand != rhs.reviewBand { return lhs.reviewBand < rhs.reviewBand }
            if lhs.matchBand != rhs.matchBand { return lhs.matchBand < rhs.matchBand }
            if lhs.lastTouched != rhs.lastTouched { return lhs.lastTouched < rhs.lastTouched }
            return lhs.sourceIndex < rhs.sourceIndex
        }
    }
}
