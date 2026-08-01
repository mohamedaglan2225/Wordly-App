import Foundation
import Observation
import OSLog

/// Drives the vocabulary feed: loading, paging, reveal state and every write
/// into the persistence stores.
@Observable
final class VocabularyViewModel {

    /// What the feed should be showing.
    enum LoadState: Equatable {
        case loading
        case loaded
        case empty
        case failed
    }

    private(set) var state: LoadState = .loading
    private(set) var words: [VocabularyWord] = []

    /// The word currently filling the screen. Bound to the scroll position.
    var visibleWordID: String?

    /// Words whose definition has been revealed in this session.
    private(set) var revealedWordIDs: Set<String> = []

    let toast = ToastPresenter()

    @ObservationIgnored private let repository: VocabularyRepository
    @ObservationIgnored private let progressStore: LearningProgressStore
    @ObservationIgnored private let preferences: UserPreferences
    @ObservationIgnored private let haptics: HapticsClient
    @ObservationIgnored private let speaker: PronunciationSpeaker
    @ObservationIgnored private let logger = Logger(subsystem: "com.wordly.app", category: "VocabularyFeed")

    /// The word the feed was programmatically restored to on launch.
    ///
    /// Held by id rather than by a boolean flag so that the restore is
    /// identified by *which* word settled, not by call ordering — the scroll
    /// view may or may not report a change for a position it was already at.
    @ObservationIgnored private var restoredWordID: String?

    init(
        repository: VocabularyRepository,
        progressStore: LearningProgressStore,
        preferences: UserPreferences,
        haptics: HapticsClient,
        speaker: PronunciationSpeaker
    ) {
        self.repository = repository
        self.progressStore = progressStore
        self.preferences = preferences
        self.haptics = haptics
        self.speaker = speaker
    }

    // MARK: Derived state

    var currentIndex: Int {
        guard let visibleWordID,
              let index = words.firstIndex(where: { $0.id == visibleWordID })
        else { return 0 }
        return index
    }

    var currentWord: VocabularyWord? {
        guard words.indices.contains(currentIndex) else { return nil }
        return words[currentIndex]
    }

    var currentTheme: AtmosphereTheme {
        currentWord?.atmosphere ?? .fallback
    }

    /// "Today · 2 of 6" — always says what the numbers mean.
    var progressText: String {
        guard !words.isEmpty else { return "Today" }
        return "Today · \(currentIndex + 1) of \(words.count)"
    }

    var progressFraction: Double {
        guard !words.isEmpty else { return 0 }
        return Double(currentIndex + 1) / Double(words.count)
    }

    var isCurrentWordSaved: Bool {
        guard let id = currentWord?.id else { return false }
        return progressStore.isSaved(id)
    }

    /// The first-use hint is shown only on the very first word, and only until
    /// the user has swiped once.
    var showsSwipeHint: Bool {
        !preferences.hasCompletedSwipeTutorial && currentIndex == 0 && words.count > 1
    }

    func isRevealed(_ wordID: String) -> Bool {
        revealedWordIDs.contains(wordID)
    }

    func isSaved(_ wordID: String) -> Bool {
        progressStore.isSaved(wordID)
    }

    func status(for wordID: String) -> LearningStatus {
        progressStore.status(for: wordID)
    }

    func isSpeaking(_ wordID: String) -> Bool {
        speaker.isSpeaking(wordID)
    }

    // MARK: Loading

    func load() async {
        state = .loading
        do {
            let loaded = try await repository.loadWords()
            words = loaded
            state = loaded.isEmpty ? .empty : .loaded
            if !loaded.isEmpty {
                restoreLastViewedWord()
            }
        } catch {
            // The user sees calm copy; the detail goes to the log.
            logger.error("Vocabulary load failed: \(error.localizedDescription, privacy: .public)")
            words = []
            state = .failed
        }
    }

    func retry() async {
        await load()
    }

    /// Positions the feed on the word the user last saw, falling back to the
    /// first word if that id is no longer part of the set.
    private func restoreLastViewedWord() {
        let restored = preferences.lastViewedWordID.flatMap { id in
            words.first(where: { $0.id == id })?.id
        }
        restoredWordID = restored ?? words.first?.id
        visibleWordID = restoredWordID
    }

    // MARK: Paging

    /// Called when the scroll view settles on a new page.
    func handleVisibleWordChange(to newID: String?) {
        guard let newID, words.contains(where: { $0.id == newID }) else { return }

        speaker.stop()
        preferences.lastViewedWordID = newID

        // The feed settling onto the word it was restored to is not a swipe.
        let isRestoreSettling = newID == restoredWordID
        restoredWordID = nil
        guard !isRestoreSettling else { return }

        // A completed swipe retires the first-use hint for good.
        if !preferences.hasCompletedSwipeTutorial {
            preferences.hasCompletedSwipeTutorial = true
        }
        haptics(.pageSettled)
        // Reveal is the likely next interaction on a freshly settled page;
        // warming the generator now keeps that tap's feedback immediate.
        haptics.prepare(.reveal)
    }

    /// Moves to the next word, wrapping at the end of the set.
    func advanceToNextWord() {
        guard !words.isEmpty else { return }
        let nextIndex = (currentIndex + 1) % words.count
        visibleWordID = words[nextIndex].id
    }

    // MARK: Interactions

    func reveal(_ wordID: String) {
        guard !revealedWordIDs.contains(wordID) else { return }
        revealedWordIDs.insert(wordID)
        haptics(.reveal)
    }

    func toggleSaved(_ wordID: String) {
        let isNowSaved = progressStore.toggleSaved(for: wordID)
        if isNowSaved {
            haptics(.saveConfirmed)
            toast.show("Saved to your collection")
        } else {
            haptics(.saveRemoved)
            toast.show("Removed from your collection")
        }
    }

    func recordAssessment(_ status: LearningStatus, for wordID: String) {
        progressStore.setStatus(status, for: wordID)

        switch status {
        case .knewIt:
            haptics(.assessment)
        case .savedForLater:
            haptics(.saveConfirmed)
            toast.show("Saved to your collection")
        case .stillLearning, .unknown:
            haptics(.selection)
        }
    }

    func speak(_ word: VocabularyWord) {
        speaker.speak(word.word, wordID: word.id)
    }

    func stopSpeaking() {
        speaker.stop()
    }
}
