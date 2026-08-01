import XCTest
@testable import Wordly

/// Covers the bundled dataset and the repository that reads it.
final class VocabularyDataTests: XCTestCase {

    // MARK: Bundled JSON

    func testBundledVocabularyDecodesIntoWords() throws {
        let url = try XCTUnwrap(
            Bundle(for: Self.self).url(forResource: "vocabulary", withExtension: "json")
                ?? Bundle.main.url(forResource: "vocabulary", withExtension: "json"),
            "vocabulary.json must ship inside the app bundle"
        )

        let file = try JSONDecoder().decode(VocabularyFile.self, from: Data(contentsOf: url))

        XCTAssertEqual(file.version, 1)
        XCTAssertGreaterThanOrEqual(file.words.count, 6, "The design calls for at least six words")
    }

    func testBundledVocabularyContainsTheWordsFromTheDesign() async throws {
        let words = try await LocalVocabularyRepository(bundle: .hostApp).loadWords()
        let names = Set(words.map(\.word))

        for expected in ["Ephemeral", "Sonder", "Liminal", "Laconic", "Pellucid"] {
            XCTAssertTrue(names.contains(expected), "Expected the design's word '\(expected)'")
        }
    }

    func testBundledVocabularyHasUniqueIdentifiersAndCompleteFields() async throws {
        let words = try await LocalVocabularyRepository(bundle: .hostApp).loadWords()

        XCTAssertEqual(Set(words.map(\.id)).count, words.count, "Word identifiers must be unique")

        for word in words {
            XCTAssertFalse(word.word.isEmpty, "\(word.id) has no word")
            XCTAssertFalse(word.phonetic.isEmpty, "\(word.id) has no phonetic")
            XCTAssertFalse(word.partOfSpeech.isEmpty, "\(word.id) has no part of speech")
            XCTAssertFalse(word.definition.isEmpty, "\(word.id) has no definition")
            XCTAssertFalse(word.example.isEmpty, "\(word.id) has no example")
            XCTAssertFalse(word.category.isEmpty, "\(word.id) has no category")
            XCTAssertTrue(
                word.example.localizedCaseInsensitiveContains(word.word.prefix(5)),
                "\(word.id)'s example sentence should actually use the word"
            )
        }
    }

    func testEveryAtmosphereThemeIsExercisedByTheDataset() async throws {
        let words = try await LocalVocabularyRepository(bundle: .hostApp).loadWords()
        let used = Set(words.map(\.atmosphere))
        XCTAssertGreaterThanOrEqual(used.count, 5, "The theme system should be visibly varied")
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
          "version": 1,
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
