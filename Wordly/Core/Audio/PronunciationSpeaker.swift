import AVFoundation
import Foundation
import Observation
import OSLog

/// Speaks vocabulary words with `AVSpeechSynthesizer`.
///
/// Entirely on-device — there is no pronunciation API call anywhere in the app.
/// Requests while speech is already in flight are coalesced rather than queued,
/// so rapid taps cannot stack up a backlog of utterances.
@Observable
final class PronunciationSpeaker {

    /// The word currently being spoken, if any.
    private(set) var speakingWordID: String?

    @ObservationIgnored private let synthesizer = AVSpeechSynthesizer()
    @ObservationIgnored private let delegateProxy = SpeechDelegateProxy()
    @ObservationIgnored private let logger = Logger(subsystem: "com.wordly.app", category: "Pronunciation")
    @ObservationIgnored private var hasConfiguredSession = false

    init() {
        delegateProxy.onFinish = { [weak self] in
            self?.speakingWordID = nil
        }
        synthesizer.delegate = delegateProxy
    }

    func isSpeaking(_ wordID: String) -> Bool {
        speakingWordID == wordID
    }

    /// Speaks `word`. A repeat request for the word already being spoken is
    /// ignored; a request for a different word replaces the current utterance.
    func speak(_ word: String, wordID: String) {
        guard speakingWordID != wordID else { return }

        configureAudioSessionIfNeeded()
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

    /// Stops any in-flight speech — called when the user swipes to a new word.
    func stop() {
        guard speakingWordID != nil else { return }
        synthesizer.stopSpeaking(at: .immediate)
        speakingWordID = nil
    }

    // MARK: Private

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

    private func configureAudioSessionIfNeeded() {
        #if os(iOS)
        guard !hasConfiguredSession else { return }
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true, options: [])
            hasConfiguredSession = true
        } catch {
            // Non-fatal: speech still plays with the default session.
            logger.warning("Audio session setup failed: \(error.localizedDescription, privacy: .public)")
        }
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
