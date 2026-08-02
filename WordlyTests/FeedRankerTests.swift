import XCTest
@testable import Wordly

/// Covers the whole feed-ordering policy: onboarding personalization, review
/// resurfacing, and the guarantee that neither can shrink the feed.
final class FeedRankerTests: XCTestCase {

    private let ranker = FeedRanker()

    private func ids(_ words: [VocabularyWord]) -> [String] {
        words.map(\.id)
    }

    // MARK: Personalization

    func testMatchingLevelAndInterestOutranksEverythingElse() {
        let words = [
            .stub(id: "neither", level: .beginner, category: "Lifestyle"),
            .stub(id: "interestOnly", level: .beginner, category: "Science"),
            .stub(id: "levelOnly", level: .advanced, category: "Lifestyle"),
            VocabularyWord.stub(id: "both", level: .advanced, category: "Science"),
        ]

        let ranked = ranker.rank(
            words,
            personalization: .init(level: .advanced, interests: [.science]),
            review: [:]
        )

        XCTAssertEqual(ids(ranked), ["both", "levelOnly", "interestOnly", "neither"])
    }

    func testLevelOutranksInterestWhenOnlyOneCanMatch() {
        let words = [
            .stub(id: "interestOnly", level: .beginner, category: "Business"),
            VocabularyWord.stub(id: "levelOnly", level: .advanced, category: "Lifestyle"),
        ]

        let ranked = ranker.rank(
            words,
            personalization: .init(level: .advanced, interests: [.business]),
            review: [:]
        )

        XCTAssertEqual(ids(ranked), ["levelOnly", "interestOnly"])
    }

    func testInterestMatchingIsCaseInsensitive() {
        let words = [
            .stub(id: "other", category: "Lifestyle"),
            VocabularyWord.stub(id: "shouty", category: "SCIENCE"),
        ]

        let ranked = ranker.rank(words, personalization: .init(level: nil, interests: [.science]), review: [:])

        XCTAssertEqual(ids(ranked).first, "shouty")
    }

    func testNoSelectionsLeavesTheSourceOrderUntouched() {
        let words = (1...6).map { VocabularyWord.stub(id: "w\($0)") }

        let ranked = ranker.rank(words, personalization: .none, review: [:])

        XCTAssertEqual(ids(ranked), ids(words), "With nothing selected there is nothing to reorder")
    }

    func testEqualRankingWordsKeepTheirSourceOrder() {
        // All four match the level equally, so only source order can separate them.
        let words = (1...4).map { VocabularyWord.stub(id: "w\($0)", level: .beginner, category: "Science") }

        let ranked = ranker.rank(
            words,
            personalization: .init(level: .beginner, interests: [.science]),
            review: [:]
        )

        XCTAssertEqual(ids(ranked), ["w1", "w2", "w3", "w4"])
    }

    // MARK: Never filters

    func testRankingNeverDropsAWord() {
        let words = (1...20).map {
            VocabularyWord.stub(id: "w\($0)", level: .beginner, category: "Lifestyle")
        }

        // A selection that matches nothing at all in the set.
        let ranked = ranker.rank(
            words,
            personalization: .init(level: .advanced, interests: [.economics, .technology]),
            review: [:]
        )

        XCTAssertEqual(ranked.count, words.count, "Personalization reorders; it must never filter")
        XCTAssertEqual(Set(ids(ranked)), Set(ids(words)))
    }

    func testAUserCannotEndUpWithAnEmptyFeed() {
        let words = [VocabularyWord.stub(id: "only", level: .beginner, category: "Science")]

        for level in VocabularyLevel.allCases {
            for interest in Interest.allCases {
                let ranked = ranker.rank(
                    words,
                    personalization: .init(level: level, interests: [interest]),
                    review: [:]
                )
                XCTAssertEqual(ranked.count, 1, "level \(level) + interest \(interest) emptied the feed")
            }
        }
    }

    func testAnEmptySourceStaysEmptyRatherThanCrashing() {
        XCTAssertTrue(ranker.rank([], personalization: .none, review: [:]).isEmpty)
    }

    // MARK: Review resurfacing

    func testStillLearningWordsComeBackFirst() {
        let words = [
            .stub(id: "fresh"),
            .stub(id: "known"),
            VocabularyWord.stub(id: "struggled"),
        ]
        let review = [
            "known": FeedRanker.Review(status: .knewIt, updatedAt: .now),
            "struggled": FeedRanker.Review(status: .stillLearning, updatedAt: .now),
        ]

        let ranked = ranker.rank(words, personalization: .none, review: review)

        XCTAssertEqual(ids(ranked), ["struggled", "fresh", "known"])
    }

    func testSavedForLaterWordsResurfaceAheadOfUnseenWords() {
        let words = [
            .stub(id: "fresh"),
            VocabularyWord.stub(id: "bookmarked"),
        ]
        let review = ["bookmarked": FeedRanker.Review(status: .savedForLater, updatedAt: .now)]

        let ranked = ranker.rank(words, personalization: .none, review: review)

        XCTAssertEqual(ids(ranked), ["bookmarked", "fresh"])
    }

    func testStillLearningOutranksSavedForLater() {
        let words = [
            .stub(id: "bookmarked"),
            VocabularyWord.stub(id: "struggled"),
        ]
        let review = [
            "bookmarked": FeedRanker.Review(status: .savedForLater, updatedAt: .now),
            "struggled": FeedRanker.Review(status: .stillLearning, updatedAt: .now),
        ]

        let ranked = ranker.rank(words, personalization: .none, review: review)

        XCTAssertEqual(ids(ranked), ["struggled", "bookmarked"], "Not knowing a word is a stronger signal than bookmarking it")
    }

    func testKnownWordsNeverOutrankWordsThatNeedReview() {
        let words = [
            .stub(id: "known"),
            .stub(id: "struggled"),
            VocabularyWord.stub(id: "bookmarked"),
        ]
        let now = Date.now
        let review = [
            // The oldest record, so only the band can demote it.
            "known": FeedRanker.Review(status: .knewIt, updatedAt: now.addingTimeInterval(-9_000)),
            "struggled": FeedRanker.Review(status: .stillLearning, updatedAt: now),
            "bookmarked": FeedRanker.Review(status: .savedForLater, updatedAt: now),
        ]

        let ranked = ranker.rank(words, personalization: .none, review: review)

        XCTAssertEqual(ids(ranked).last, "known")
    }

    func testTheLeastRecentlySeenReviewWordComesFirst() {
        let words = [
            .stub(id: "recent"),
            .stub(id: "oldest"),
            VocabularyWord.stub(id: "middle"),
        ]
        let now = Date.now
        let review = [
            "recent": FeedRanker.Review(status: .stillLearning, updatedAt: now),
            "oldest": FeedRanker.Review(status: .stillLearning, updatedAt: now.addingTimeInterval(-7_200)),
            "middle": FeedRanker.Review(status: .stillLearning, updatedAt: now.addingTimeInterval(-3_600)),
        ]

        let ranked = ranker.rank(words, personalization: .none, review: review)

        XCTAssertEqual(ids(ranked), ["oldest", "middle", "recent"], "Most overdue first")
    }

    // MARK: The two policies together

    func testReviewNeedOutranksPersonalizationButPersonalizationOrdersTheRest() {
        let words = [
            .stub(id: "perfectMatch", level: .advanced, category: "Science"),
            .stub(id: "unrelated", level: .beginner, category: "Lifestyle"),
            VocabularyWord.stub(id: "struggledUnrelated", level: .beginner, category: "Lifestyle"),
        ]
        let review = ["struggledUnrelated": FeedRanker.Review(status: .stillLearning, updatedAt: .now)]

        let ranked = ranker.rank(
            words,
            personalization: .init(level: .advanced, interests: [.science]),
            review: review
        )

        XCTAssertEqual(
            ids(ranked),
            ["struggledUnrelated", "perfectMatch", "unrelated"],
            "A word needing review leads even though it matches nothing the user chose"
        )
    }

    func testAssessedWordsAreNotReorderedByOnboardingAnswers() {
        // Both need review; one matches the user's answers perfectly. The
        // user's own assessment recency is what decides, not the onboarding form.
        let words = [
            .stub(id: "matchesButRecent", level: .advanced, category: "Science"),
            VocabularyWord.stub(id: "mismatchButOverdue", level: .beginner, category: "Lifestyle"),
        ]
        let now = Date.now
        let review = [
            "matchesButRecent": FeedRanker.Review(status: .stillLearning, updatedAt: now),
            "mismatchButOverdue": FeedRanker.Review(status: .stillLearning, updatedAt: now.addingTimeInterval(-5_000)),
        ]

        let ranked = ranker.rank(
            words,
            personalization: .init(level: .advanced, interests: [.science]),
            review: review
        )

        XCTAssertEqual(ids(ranked), ["mismatchButOverdue", "matchesButRecent"])
    }

    // MARK: Determinism

    func testRankingIsDeterministicAcrossRepeatedRuns() {
        let words = (1...30).map {
            VocabularyWord.stub(
                id: "w\($0)",
                level: VocabularyLevel.allCases[$0 % 3],
                category: Interest.allCases[$0 % Interest.allCases.count].category
            )
        }
        let personalization = FeedRanker.Personalization(level: .intermediate, interests: [.science, .business])

        let first = ids(ranker.rank(words, personalization: personalization, review: [:]))
        for _ in 0..<5 {
            XCTAssertEqual(ids(ranker.rank(words, personalization: personalization, review: [:])), first)
        }
    }
}
