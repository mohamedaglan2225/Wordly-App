import SwiftUI
#if canImport(UIKit)
import UIKit
#endif

/// The intentional haptic vocabulary of the app, transcribed from the Figma
/// haptic table. Keeping it as a closed set is what stops haptics from creeping
/// into every tap.
enum HapticEvent: Equatable, Sendable {
    /// Selecting an onboarding goal, level or interest.
    case selection
    /// Revealing a definition.
    case reveal
    /// A new word settling into place.
    case pageSettled
    /// Marking a word as known.
    case assessment
    /// Confirming a save / bookmark.
    case saveConfirmed
    /// Removing a bookmark — deliberately lighter than saving.
    case saveRemoved
    /// Finishing onboarding.
    case onboardingComplete
}

/// A tiny dependency-injected haptics façade.
///
/// Closure-based rather than protocol-based so tests and previews can swap in
/// ``noop`` (or a recording double) without a class hierarchy.
struct HapticsClient {
    /// Plays the feedback associated with an event.
    var play: (HapticEvent) -> Void
    /// Warms up the Taptic Engine ahead of an imminent event.
    var prepare: (HapticEvent) -> Void

    func callAsFunction(_ event: HapticEvent) {
        play(event)
    }
}

extension HapticsClient {
    /// Does nothing. Used by previews, unit tests and UI tests.
    static let noop = HapticsClient(play: { _ in }, prepare: { _ in })
}

#if canImport(UIKit)
extension HapticsClient {
    /// UIKit-backed implementation.
    static let live: HapticsClient = {
        let engine = HapticEngine()
        return HapticsClient(
            play: { event in engine.play(event) },
            prepare: { event in engine.prepare(event) }
        )
    }()
}

/// Owns the feedback generators so they can be prepared and reused rather than
/// allocated on every tap.
private final class HapticEngine {
    private let soft = UIImpactFeedbackGenerator(style: .soft)
    private let light = UIImpactFeedbackGenerator(style: .light)
    private let medium = UIImpactFeedbackGenerator(style: .medium)
    private let notification = UINotificationFeedbackGenerator()

    func prepare(_ event: HapticEvent) {
        switch event {
        case .selection, .reveal: soft.prepare()
        case .pageSettled: light.prepare()
        case .assessment: medium.prepare()
        case .saveConfirmed, .onboardingComplete: notification.prepare()
        case .saveRemoved: light.prepare()
        }
    }

    func play(_ event: HapticEvent) {
        switch event {
        case .selection:
            soft.impactOccurred()
        case .reveal:
            soft.impactOccurred(intensity: 0.7)
        case .pageSettled:
            light.impactOccurred()
        case .assessment:
            medium.impactOccurred()
        case .saveConfirmed:
            notification.notificationOccurred(.success)
        case .saveRemoved:
            light.impactOccurred(intensity: 0.6)
        case .onboardingComplete:
            notification.notificationOccurred(.success)
        }
    }
}
#else
extension HapticsClient {
    static let live = HapticsClient.noop
}
#endif

// MARK: - Environment

private struct HapticsClientKey: EnvironmentKey {
    static let defaultValue: HapticsClient = .live
}

extension EnvironmentValues {
    var haptics: HapticsClient {
        get { self[HapticsClientKey.self] }
        set { self[HapticsClientKey.self] = newValue }
    }
}
