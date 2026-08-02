#if canImport(UIKit)
import UIKit
#endif

/// The app's haptic events, transcribed from the Figma haptic table.
/// A closed set keeps feedback intentional.
enum HapticEvent: Equatable, Sendable {
    /// Selecting an onboarding level or interest.
    case selection
    /// Moving between screens: Get Started, Continue, Back, Start Learning.
    /// The lightest event: it follows a selection tap, so it stays under it.
    case navigation
    /// Revealing a definition.
    case reveal
    /// A new word settling into place.
    case pageSettled
    /// Marking a word as known.
    case assessment
    /// Confirming a save for review.
    case saveConfirmed
    /// Removing a word from review. Lighter than saving.
    case saveRemoved
    /// A write that did not reach the store.
    case failure
    /// Finishing onboarding.
    case onboardingComplete
}

/// A tiny dependency-injected haptics façade.
///
/// Closure-based so tests and previews can swap in ``noop`` (or a recording
/// double) without a class hierarchy.
///
/// Owned by the view models; views do not fire haptics directly, so a control
/// and its action cannot both fire.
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
        case .pageSettled, .navigation, .saveRemoved: light.prepare()
        case .assessment: medium.prepare()
        case .saveConfirmed, .onboardingComplete, .failure: notification.prepare()
        }
    }

    func play(_ event: HapticEvent) {
        switch event {
        case .selection:
            soft.impactOccurred()
        case .navigation:
            light.impactOccurred(intensity: 0.55)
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
        case .failure:
            notification.notificationOccurred(.error)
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
