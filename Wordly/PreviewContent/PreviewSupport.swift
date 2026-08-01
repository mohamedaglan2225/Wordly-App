import Foundation

/// A repository whose result is scripted, so previews, unit tests and UI tests
/// can exercise the loading, empty and failure paths of the vocabulary feed.
struct StubVocabularyRepository: VocabularyRepository {
    let result: Result<[VocabularyWord], Error>
    /// Optional artificial delay, used to hold the loading skeleton on screen.
    var delay: Duration = .zero

    init(result: Result<[VocabularyWord], Error>, delay: Duration = .zero) {
        self.result = result
        self.delay = delay
    }

    func loadWords() async throws -> [VocabularyWord] {
        if delay > .zero {
            try? await Task.sleep(for: delay)
        }
        return try result.get()
    }
}

extension VocabularyWord {
    /// A short, hand-written set used by previews and tests.
    static let previewSamples: [VocabularyWord] = [
        VocabularyWord(
            id: "ephemeral",
            word: "Ephemeral",
            phonetic: "/ɪˈfɛm.ər.əl/",
            partOfSpeech: "adjective",
            definition: "Lasting for a very short time; transitory by nature.",
            example: "The ephemeral beauty of cherry blossoms makes each spring feel precious.",
            category: "Philosophy",
            level: .intermediate,
            atmosphere: .warm
        ),
        VocabularyWord(
            id: "sonder",
            word: "Sonder",
            phonetic: "/ˈsɒn.dər/",
            partOfSpeech: "noun",
            definition: "The realization that each passer-by has a life as vivid and complex as your own.",
            example: "Watching the crowd from the café window filled him with a quiet sonder.",
            category: "Psychology",
            level: .advanced,
            atmosphere: .violet
        ),
        VocabularyWord(
            id: "counterintuitive",
            word: "Counterintuitive",
            phonetic: "/ˌkaʊn.tə.rɪnˈtjuː.ɪ.tɪv/",
            partOfSpeech: "adjective",
            definition: "Contrary to what intuition or common sense would suggest.",
            example: "It feels counterintuitive, but slowing down early made the whole project finish sooner.",
            category: "Science",
            level: .intermediate,
            atmosphere: .cosmic
        ),
    ]

    static var previewSample: VocabularyWord { previewSamples[0] }
}

extension AppDependencies {
    /// Fully isolated dependency graph for previews: an in-memory SwiftData
    /// store, a scratch defaults suite and silent haptics.
    static let preview: AppDependencies = makePreview(
        repository: StubVocabularyRepository(result: .success(VocabularyWord.previewSamples))
    )

    static func makePreview(repository: VocabularyRepository) -> AppDependencies {
        let suiteName = "com.wordly.preview.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suiteName) ?? .standard

        let progressStore: LearningProgressStore
        do {
            progressStore = try LearningProgressStore.inMemory()
        } catch {
            preconditionFailure("Preview store unavailable: \(error)")
        }

        return AppDependencies(
            preferences: UserPreferences(defaults: defaults),
            progressStore: progressStore,
            repository: repository,
            haptics: .noop
        )
    }
}
