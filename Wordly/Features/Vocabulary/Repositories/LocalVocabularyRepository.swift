import Foundation
import OSLog

/// Reads the vocabulary set from a JSON file bundled with the app.
///
/// Offline-first by construction: there is no network path at all. Decoding
/// failures are surfaced as typed errors and logged — never swallowed.
struct LocalVocabularyRepository: VocabularyRepository {
    private let bundle: Bundle
    private let resourceName: String
    private let logger = Logger(subsystem: WordlyLog.subsystem, category: "VocabularyRepository")

    init(bundle: Bundle = .main, resourceName: String = "vocabulary") {
        self.bundle = bundle
        self.resourceName = resourceName
    }

    func loadWords() async throws -> [VocabularyWord] {
        guard let url = bundle.url(forResource: resourceName, withExtension: "json") else {
            logger.error("Vocabulary resource '\(resourceName, privacy: .public).json' not found in bundle.")
            throw VocabularyRepositoryError.resourceNotFound(name: resourceName)
        }

        do {
            let data = try Data(contentsOf: url)
            let file = try JSONDecoder().decode(VocabularyFile.self, from: data)
            logger.debug("Loaded \(file.words.count) words from \(resourceName, privacy: .public).json")
            return file.words
        } catch let error as DecodingError {
            logger.error("Vocabulary decoding failed: \(String(describing: error), privacy: .public)")
            throw VocabularyRepositoryError.decodingFailed(description: String(describing: error))
        } catch {
            logger.error("Vocabulary read failed: \(error.localizedDescription, privacy: .public)")
            throw VocabularyRepositoryError.decodingFailed(description: error.localizedDescription)
        }
    }
}
