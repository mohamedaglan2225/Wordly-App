import AVFoundation
import Foundation
import Observation
import OSLog

/// Speaks vocabulary words with `AVSpeechSynthesizer`.
///
/// Entirely on-device — there is no pronunciation API call anywhere in the app.
/// Requests while speech is already in flight are coalesced rather than queued,
/// so rapid taps cannot stack up a backlog of utterances.
///
/// The audio session is activated only for the duration of an utterance and
/// deactivated as soon as it ends, is cancelled, or the app leaves the
/// foreground. Holding `.duckOthers` open for the process lifetime would leave
/// the user's music quiet long after Wordly stopped talking.
@Observable
final class PronunciationSpeaker {

    /// The word currently being spoken, if any.
    private(set) var speakingWordID: String?

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private let delegateProxy = SpeechDelegateProxy()
    @ObservationIgnored private let logger = Logger(subsystem: WordlyLog.subsystem, category: "Pronunciation")
    @ObservationIgnored private var isSessionActive = false

    init() {
        delegateProxy.onFinish = { [weak self] in
            self?.handleSpeechEnded()
        }
        synthesizer.delegate = delegateProxy
    }

    func isSpeaking(_ wordID: String) -> Bool {
        speakingWordID == wordID
    }

    /// Whether the shared audio session is currently held. Exposed so tests can
    /// assert the session is not left open after speech ends.
    var holdsAudioSession: Bool { isSessionActive }

    /// Speaks `word`. A repeat request for the word already being spoken is
    /// ignored; a request for a different word replaces the current utterance.
    func speak(_ word: String, wordID: String) {
        guard speakingWordID != wordID else { return }

        activateSession()
        synthesizer.stopSpeaking(at: .immediate)

        let utterance = AVSpeechUtterance(string: word)
        utterance.voice = Self.preferredVoice()
        // A little below default: vocabulary words benefit from a clear,
        // unhurried reading.
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate * 0.88
        utterance.pitchMultiplier = 1.0
        utterance.postUtteranceDelay = 0

        speakingWordID = wordID
        synthesizer.speak(utterance)
    }

    /// Stops any in-flight speech — called when the user swipes to a new word
    /// or the app leaves the foreground. Safe to call when nothing is playing.
    func stop() {
        guard speakingWordID != nil || isSessionActive else { return }
        speakingWordID = nil
        synthesizer.stopSpeaking(at: .immediate)
        deactivateSession()
    }

    // MARK: Private

    /// Called by the synthesizer delegate on both finish and cancel.
    ///
    /// `stopSpeaking(at:)` also reports a cancel, so this can arrive after
    /// ``stop()`` has already tidied up. Both paths are idempotent.
    private func handleSpeechEnded() {
        speakingWordID = nil
        deactivateSession()
    }

    /// Picks an English voice, preferring the user's own locale when it is an
    /// English one. Returns `nil` if nothing matches, which makes
    /// `AVSpeechSynthesizer` fall back to the system default rather than fail.
    private static func preferredVoice() -> AVSpeechSynthesisVoice? {
        let preferredLanguage = Locale.preferredLanguages.first ?? "en-US"
        if preferredLanguage.hasPrefix("en"), let voice = AVSpeechSynthesisVoice(language: preferredLanguage) {
            return voice
        }
        return AVSpeechSynthesisVoice(language: "en-US")
            ?? AVSpeechSynthesisVoice.speechVoices().first { $0.language.hasPrefix("en") }
    }

    private func activateSession() {
        #if os(iOS)
        guard !isSessionActive else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: [])
            isSessionActive = true
        } catch {
            // Non-fatal: speech still plays with the default session.
            logger.warning("Audio session activation failed: \(error.localizedDescription, privacy: .public)")
        }
        #endif
    }

    private func deactivateSession() {
        #if os(iOS)
        guard isSessionActive else { return }
        // Cleared first so a failed deactivation cannot strand the flag on.
        isSessionActive = false
        do {
            try AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
        } catch {
            // Deactivating while the engine is still winding down is common and
            // harmless — the session ends either way. Logged at debug so a
            // routine race does not read as a fault.
            logger.debug("Audio session deactivation returned: \(error.localizedDescription, privacy: .public)")
        }
        #else
        isSessionActive = false
        #endif
    }
}

/// `AVSpeechSynthesizerDelegate` requires an `NSObject`, so the conformance
/// lives in a small proxy rather than forcing the observable model to inherit.
private final class SpeechDelegateProxy: NSObject, AVSpeechSynthesizerDelegate {
    var onFinish: (() -> Void)?

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        notifyFinished()
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        notifyFinished()
    }

    private nonisolated func notifyFinished() {
        Task { @MainActor in
            self.onFinish?()
        }
    }
}
