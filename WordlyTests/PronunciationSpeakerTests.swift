import XCTest
@testable import Wordly

/// Covers the pronunciation state machine and the audio-session lifecycle —
/// the parts that have to behave whether or not a voice is actually available.
///
/// What these tests *cannot* cover is whether other apps' audio is audibly
/// restored: that needs a real device with music playing. See the manual QA
/// notes in the README.
final class PronunciationSpeakerTests: XCTestCase {

    private var speaker: PronunciationSpeaker!

    override func setUp() {
        speaker = PronunciationSpeaker()
    }

    override func tearDown() {
        speaker.stop()
        speaker = nil
    }

    // MARK: Speaking state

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

    // MARK: Audio session lifecycle

    func testNoAudioSessionIsHeldBeforeAnythingIsSpoken() {
        XCTAssertFalse(speaker.holdsAudioSession, "A freshly built speaker must not duck anyone's audio")
    }

    func testStoppingReleasesTheAudioSession() {
        speaker.speak("Ephemeral", wordID: "ephemeral")
        speaker.stop()

        XCTAssertFalse(
            speaker.holdsAudioSession,
            "Leaving the session active keeps other apps ducked long after Wordly stopped talking"
        )
    }

    func testRapidWordChangesLeaveExactlyOneSessionToRelease() {
        for id in ["a", "b", "c", "d", "e"] {
            speaker.speak(id.uppercased(), wordID: id)
        }
        speaker.stop()

        XCTAssertFalse(speaker.holdsAudioSession)
        XCTAssertNil(speaker.speakingWordID)
    }

    func testRepeatedStopsAreHarmless() {
        speaker.speak("Ephemeral", wordID: "ephemeral")

        for _ in 0..<5 {
            speaker.stop()
        }

        XCTAssertFalse(speaker.holdsAudioSession)
        XCTAssertNil(speaker.speakingWordID)
    }

    func testSpeakingAgainAfterStoppingWorks() {
        speaker.speak("Ephemeral", wordID: "ephemeral")
        speaker.stop()
        speaker.speak("Sonder", wordID: "sonder")

        XCTAssertEqual(speaker.speakingWordID, "sonder", "Releasing the session must not wedge the speaker")
    }

    // MARK: Integration with the feed

    func testSwipingToAnotherWordStopsPlaybackAndReleasesTheSession() async throws {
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
        XCTAssertFalse(speaker.holdsAudioSession, "Paging away also hands the audio session back")
    }

    func testStopSpeakingFromTheViewModelReleasesTheSession() async throws {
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

        // This is what the scene-phase handler calls when the app backgrounds.
        viewModel.stopSpeaking()

        XCTAssertFalse(speaker.holdsAudioSession)
    }
}
