import Foundation

/// Source of vocabulary content.
///
/// The methods are `async throws` even though today's only implementation reads
/// a bundled file synchronously. That keeps the call sites — and therefore the
/// whole presentation layer — unchanged when a network-backed implementation
/// replaces the local one.
protocol VocabularyRepository {
    /// Returns the words that make up the user's set.
    func loadWords() async throws -> [VocabularyWord]
}

/// Failures the vocabulary layer can report.
enum VocabularyRepositoryError: LocalizedError, Equatable {
    /// The dataset could not be located in the bundle.
    case resourceNotFound(name: String)
    /// The dataset was found but could not be decoded.
    case decodingFailed(description: String)
    /// A simulated failure, used by previews and tests.
    case simulated

    var errorDescription: String? {
        switch self {
        case .resourceNotFound(let name):
            "The vocabulary dataset '\(name).json' is missing from the app bundle."
        case .decodingFailed(let description):
            "The vocabulary dataset could not be decoded: \(description)"
        case .simulated:
            "Simulated vocabulary loading failure."
        }
    }
}
