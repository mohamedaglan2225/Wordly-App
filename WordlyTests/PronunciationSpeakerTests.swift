import XCTest
@testable import Wordly

/// Covers the pronunciation state machine — the part that has to behave
/// whether or not a voice is actually available on the device.
final class PronunciationSpeakerTests: XCTestCase {

    private var speaker: PronunciationSpeaker!

    override func setUp() {
        speaker = PronunciationSpeaker()
    }

    override func tearDown() {
        speaker.stop()
        speaker = nil
    }

    func testSpeakingMarksTheWordAsActive() {
        XCTAssertNil(speaker.speakingWordID)

        speaker.speak("Ephemeral", wordID: "ephemeral")

        XCTAssertEqual(speaker.speakingWordID, "ephemeral")
        XCTAssertTrue(speaker.isSpeaking("ephemeral"))
        XCTAssertFalse(speaker.isSpeaking("sonder"))
    }

    func testRepeatedTapsOnTheSameWordAreCoalesced() {
        speaker.speak("Ephemeral", wordID: "ephemeral")

        // Ten rapid taps must not queue ten utterances.
        for _ in 0..<10 {
            speaker.speak("Ephemeral", wordID: "ephemeral")
        }

        XCTAssertEqual(speaker.speakingWordID, "ephemeral")
    }

    func testSpeakingADifferentWordReplacesTheCurrentUtterance() {
        speaker.speak("Ephemeral", wordID: "ephemeral")
        speaker.speak("Sonder", wordID: "sonder")

        XCTAssertEqual(speaker.speakingWordID, "sonder")
        XCTAssertFalse(speaker.isSpeaking("ephemeral"))
    }

    func testStoppingClearsTheActiveWord() {
        speaker.speak("Ephemeral", wordID: "ephemeral")
        speaker.stop()

        XCTAssertNil(speaker.speakingWordID)
        XCTAssertFalse(speaker.isSpeaking("ephemeral"))
    }

    func testStoppingWhenIdleIsSafe() {
        speaker.stop()
        speaker.stop()
        XCTAssertNil(speaker.speakingWordID)
    }

    func testSwipingToAnotherWordStopsPlayback() async throws {
        let suiteName = "com.wordly.tests.\(UUID().uuidString)"
        let defaults = try XCTUnwrap(UserDefaults(suiteName: suiteName))
        defer { defaults.removePersistentDomain(forName: suiteName) }

        let viewModel = VocabularyViewModel(
            repository: StubVocabularyRepository(result: .success(VocabularyWord.previewSamples)),
            progressStore: try LearningProgressStore.inMemory(),
            preferences: UserPreferences(defaults: defaults),
            haptics: .noop,
            speaker: speaker
        )
        await viewModel.load()

        viewModel.speak(VocabularyWord.previewSamples[0])
        XCTAssertTrue(viewModel.isSpeaking("ephemeral"))

        viewModel.handleVisibleWordChange(to: "sonder")

        XCTAssertNil(speaker.speakingWordID, "Paging to a new word stops the previous pronunciation")
    }
}
