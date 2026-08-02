import SwiftUI
import SwiftData
import OSLog

/// The app's composition root.
///
/// Everything the feature layers need is constructed once here and handed down
/// through the environment. That is the whole of the dependency-injection
/// story — no container, no service locator, no singletons.
@Observable
final class AppDependencies {
    let preferences: UserPreferences
    let progressStore: any LearningProgressStoring
    let repository: VocabularyRepository
    let haptics: HapticsClient
    let speaker: PronunciationSpeaker

    init(
        preferences: UserPreferences,
        progressStore: any LearningProgressStoring,
        repository: VocabularyRepository,
        haptics: HapticsClient,
        speaker: PronunciationSpeaker = PronunciationSpeaker()
    ) {
        self.preferences = preferences
        self.progressStore = progressStore
        self.repository = repository
        self.haptics = haptics
        self.speaker = speaker
    }
}

extension AppDependencies {

    private static let logger = Logger(subsystem: WordlyLog.subsystem, category: "AppDependencies")

    /// Builds the real dependency graph, honouring any UI-testing launch
    /// arguments so tests can start from a known state.
    static func live(launchArguments: [String] = ProcessInfo.processInfo.arguments) -> AppDependencies {
        let isUITesting = launchArguments.contains(LaunchArgument.uiTesting)

        let preferences = UserPreferences()
        let progressStore = makeProgressStore()

        if launchArguments.contains(LaunchArgument.resetState) {
            preferences.reset()
            progressStore.reset()
        }

        return AppDependencies(
            preferences: preferences,
            progressStore: progressStore,
            repository: makeRepository(launchArguments: launchArguments),
            haptics: isUITesting ? .noop : .live
        )
    }

    private static func makeRepository(launchArguments: [String]) -> VocabularyRepository {
        #if DEBUG
        if launchArguments.contains(LaunchArgument.simulateLoadFailure) {
            return StubVocabularyRepository(result: .failure(VocabularyRepositoryError.simulated))
        }
        if launchArguments.contains(LaunchArgument.simulateEmpty) {
            return StubVocabularyRepository(result: .success([]))
        }
        #endif
        return LocalVocabularyRepository()
    }

    /// Falls back to an in-memory store if the on-disk store cannot be opened,
    /// so a corrupt store degrades the session instead of crashing the app.
    private static func makeProgressStore() -> LearningProgressStore {
        do {
            let container = try ModelContainer(for: WordProgress.self)
            return LearningProgressStore(context: ModelContext(container))
        } catch {
            logger.error("Persistent store unavailable, continuing in memory: \(error.localizedDescription, privacy: .public)")
            if let fallback = try? LearningProgressStore.inMemory() {
                return fallback
            }
            // An in-memory SwiftData container failing is not recoverable in a
            // meaningful way; surface it loudly during development.
            preconditionFailure("Unable to create an in-memory SwiftData container.")
        }
    }
}
