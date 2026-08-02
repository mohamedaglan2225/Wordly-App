import XCTest
@testable import Wordly

/// Covers the bundled dataset and the repository that reads it.
final class VocabularyDataTests: XCTestCase {

    /// The floor the feed is designed around.
    private static let minimumWordCount = 30

    private func bundledWords() async throws -> [VocabularyWord] {
        try await LocalVocabularyRepository(bundle: .hostApp).loadWords()
    }

    // MARK: Bundled JSON

    func testBundledVocabularyDecodesIntoWords() throws {
        let url = try XCTUnwrap(
            Bundle(for: Self.self).url(forResource: "vocabulary", withExtension: "json")
                ?? Bundle.main.url(forResource: "vocabulary", withExtension: "json"),
            "vocabulary.json must ship inside the app bundle"
        )

        let file = try JSONDecoder().decode(VocabularyFile.self, from: Data(contentsOf: url))

        XCTAssertEqual(file.version, 2)
        XCTAssertGreaterThanOrEqual(
            file.words.count, Self.minimumWordCount,
            "The feed needs at least \(Self.minimumWordCount) words for personalization to mean anything"
        )
    }

    func testBundledVocabularyContainsTheWordsFromTheDesign() async throws {
        let names = Set(try await bundledWords().map(\.word))

        for expected in ["Ephemeral", "Sonder", "Liminal", "Laconic", "Pellucid", "Soliloquy"] {
            XCTAssertTrue(names.contains(expected), "Expected the design's word '\(expected)'")
        }
    }

    func testBundledVocabularyHasUniqueIdentifiersAndCompleteFields() async throws {
        let words = try await bundledWords()

        XCTAssertEqual(Set(words.map(\.id)).count, words.count, "Word identifiers must be unique")
        XCTAssertEqual(Set(words.map { $0.word.lowercased() }).count, words.count, "No word should appear twice")

        for word in words {
            XCTAssertFalse(word.word.isEmpty, "\(word.id) has no word")
            XCTAssertFalse(word.phonetic.isEmpty, "\(word.id) has no phonetic")
            XCTAssertFalse(word.partOfSpeech.isEmpty, "\(word.id) has no part of speech")
            XCTAssertFalse(word.definition.isEmpty, "\(word.id) has no definition")
            XCTAssertFalse(word.example.isEmpty, "\(word.id) has no example")
            XCTAssertFalse(word.category.isEmpty, "\(word.id) has no category")

            XCTAssertTrue(word.phonetic.hasPrefix("/") && word.phonetic.hasSuffix("/"), "\(word.id)'s phonetic is not slash-delimited")
            XCTAssertTrue(
                word.example.localizedCaseInsensitiveContains(word.word.prefix(5)),
                "\(word.id)'s example sentence should actually use the word"
            )
        }
    }

    // MARK: Coverage — what personalization depends on

    func testEveryLevelIsRepresented() async throws {
        let words = try await bundledWords()

        for level in VocabularyLevel.allCases {
            let count = words.count { $0.level == level }
            XCTAssertGreaterThanOrEqual(
                count, 3,
                "\(level.title) needs real coverage — the onboarding offers it as a choice"
            )
        }
    }

    func testEveryOnboardingInterestHasVocabularyCoverage() async throws {
        let words = try await bundledWords()

        for interest in Interest.allCases {
            let matching = words.filter { interest.matches(category: $0.category) }
            XCTAssertFalse(
                matching.isEmpty,
                "'\(interest.title)' is offered during onboarding but no word carries that category"
            )
        }
    }

    func testEveryInterestIsCoveredAtEveryLevel() async throws {
        let words = try await bundledWords()

        for interest in Interest.allCases {
            let matching = words.filter { interest.matches(category: $0.category) }
            for level in VocabularyLevel.allCases {
                XCTAssertTrue(
                    matching.contains { $0.level == level },
                    "'\(interest.title)' has no \(level.rawValue) word, so that combination cannot be honoured"
                )
            }
        }
    }

    func testEveryCategoryInTheDataSetIsAnOfferedInterest() async throws {
        let words = try await bundledWords()

        for word in words {
            XCTAssertTrue(
                Interest.allCases.contains { $0.matches(category: word.category) },
                "\(word.id) uses category '\(word.category)', which no onboarding interest can ever match"
            )
        }
    }

    func testEveryAtmosphereThemeIsExercisedByTheDataset() async throws {
        let used = Set(try await bundledWords().map(\.atmosphere))
        XCTAssertEqual(used.count, AtmosphereTheme.allCases.count, "Every theme should appear at least once")
    }

    // MARK: Personalization can never starve the feed

    func testNoCombinationOfOnboardingAnswersCanEmptyTheFeed() async throws {
        let words = try await bundledWords()
        let ranker = FeedRanker()

        for level in VocabularyLevel.allCases {
            for interest in Interest.allCases {
                let ranked = ranker.rank(
                    words,
                    personalization: .init(level: level, interests: [interest]),
                    review: [:]
                )
                XCTAssertEqual(
                    ranked.count, words.count,
                    "\(level.rawValue) + \(interest.rawValue) changed the size of the feed"
                )
            }
        }
    }

    func testTheFirstWordAlwaysMatchesTheChosenLevelAndInterest() async throws {
        let words = try await bundledWords()
        let ranker = FeedRanker()

        for level in VocabularyLevel.allCases {
            for interest in Interest.allCases {
                let first = try XCTUnwrap(
                    ranker.rank(words, personalization: .init(level: level, interests: [interest]), review: [:]).first
                )
                XCTAssertEqual(first.level, level, "\(level.rawValue) + \(interest.rawValue) did not lead with the chosen level")
                XCTAssertTrue(
                    interest.matches(category: first.category),
                    "\(level.rawValue) + \(interest.rawValue) did not lead with the chosen topic"
                )
            }
        }
    }

    // MARK: Repository behaviour

    func testRepositoryThrowsResourceNotFoundForMissingFile() async {
        let repository = LocalVocabularyRepository(bundle: .hostApp, resourceName: "does-not-exist")

        do {
            _ = try await repository.loadWords()
            XCTFail("Expected loadWords() to throw")
        } catch let error as VocabularyRepositoryError {
            XCTAssertEqual(error, .resourceNotFound(name: "does-not-exist"))
        } catch {
            XCTFail("Expected a VocabularyRepositoryError, got \(error)")
        }
    }

    func testRepositoryThrowsDecodingFailedForInvalidJSON() async throws {
        let bundle = try TemporaryResourceBundle(
            resourceName: "broken",
            contents: Data(#"{ "version": 1, "words": [ { "id": "x" } ] }"#.utf8)
        )
        defer { bundle.cleanUp() }

        let repository = LocalVocabularyRepository(bundle: bundle.bundle, resourceName: "broken")

        do {
            _ = try await repository.loadWords()
            XCTFail("Expected loadWords() to throw")
        } catch let error as VocabularyRepositoryError {
            guard case .decodingFailed = error else {
                return XCTFail("Expected .decodingFailed, got \(error)")
            }
        } catch {
            XCTFail("Expected a VocabularyRepositoryError, got \(error)")
        }
    }

    func testUnknownAtmosphereFallsBackInsteadOfFailingTheWholeDecode() throws {
        let json = """
        {
          "version": 2,
          "words": [{
            "id": "test", "word": "Test", "phonetic": "/tɛst/", "partOfSpeech": "noun",
            "definition": "A definition.", "example": "An example.",
            "category": "Science", "level": "beginner", "atmosphere": "chartreuse"
          }]
        }
        """

        let file = try JSONDecoder().decode(VocabularyFile.self, from: Data(json.utf8))

        XCTAssertEqual(file.words.count, 1, "One bad theme name must not drop the word")
        XCTAssertEqual(file.words[0].atmosphere, AtmosphereTheme.fallback)
    }
}

// MARK: - Helpers

extension Bundle {
    /// The app bundle under test — the unit-test bundle is hosted by the app,
    /// so bundled resources live in the host, not in the test bundle.
    static var hostApp: Bundle {
        Bundle(identifier: "GHammelNewUITest.com.Wordly") ?? .main
    }
}

/// A throwaway on-disk bundle used to feed the repository a malformed file.
struct TemporaryResourceBundle {
    let bundle: Bundle
    private let directory: URL

    init(resourceName: String, contents: Data) throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("WordlyTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try contents.write(to: directory.appendingPathComponent("\(resourceName).json"))

        guard let bundle = Bundle(url: directory) else {
            throw CocoaError(.fileNoSuchFile)
        }
        self.bundle = bundle
    }

    func cleanUp() {
        try? FileManager.default.removeItem(at: directory)
    }
}
