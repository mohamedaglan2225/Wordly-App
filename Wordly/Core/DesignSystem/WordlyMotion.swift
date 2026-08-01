import SwiftUI

/// Motion tokens, transcribed from the Figma motion table.
///
/// They live as `Animation` statics so call sites read `.selection`,
/// `.panelReveal` and so on. Every token is passed through
/// ``WordlyMotion/resolve(_:reduceMotion:)`` at the call site so that Reduce
/// Motion swaps springs and translations for a short opacity crossfade
/// without changing any behaviour.
extension Animation {
    /// Onboarding screen transitions — 300ms ease-out.
    static let screen = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.30)
    /// Definition panel reveal — 420ms.
    static let panelReveal = Animation.timingCurve(0.32, 0, 0.1, 1, duration: 0.42)
    /// A new word rising into place — restrained spring.
    static let wordEnter = Animation.spring(response: 0.42, dampingFraction: 0.82)
    /// Base curve for the staggered reveal content.
    static let revealStagger = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.30)
    /// Selection card / chip background and border change — 180ms.
    static let selection = Animation.easeOut(duration: 0.18)
    /// Completion ring sweep — 820ms in the design, tightened so the whole
    /// completion sequence lands under one second.
    static let completionRing = Animation.timingCurve(0.32, 0, 0.2, 1, duration: 0.62)
    /// Bookmark bounce — scale 1 → 1.22 → 1.
    static let bookmarkBounce = Animation.spring(response: 0.28, dampingFraction: 0.45)
    /// Step dot expansion — width 6 → 20.
    static let stepDot = Animation.spring(response: 0.32, dampingFraction: 0.7)
    /// Atmosphere crossfade between words.
    static let atmosphere = Animation.easeInOut(duration: 0.45)
    /// Toast in / out.
    static let toast = Animation.easeOut(duration: 0.26)
    /// Daily progress bar width change.
    static let progressBar = Animation.timingCurve(0.22, 1, 0.36, 1, duration: 0.5)
}

enum WordlyMotion {

    /// Duration used for every animation when Reduce Motion is on.
    static let reducedDuration: Double = 0.12

    /// Stagger delays for the reveal panel content, in order.
    enum RevealDelay {
        static let definition: Double = 0.055
        static let example: Double = 0.145
        static let divider: Double = 0.195
        static let assessment: Double = 0.235
        static let footer: Double = 0.270
    }

    /// Returns `base`, or a short crossfade when Reduce Motion is enabled.
    static func resolve(_ base: Animation, reduceMotion: Bool) -> Animation {
        reduceMotion ? .easeOut(duration: reducedDuration) : base
    }

    /// Returns `delay`, or zero when Reduce Motion is enabled, so staggered
    /// content appears at once rather than marching in.
    static func resolve(delay: Double, reduceMotion: Bool) -> Double {
        reduceMotion ? 0 : delay
    }
}

extension View {
    /// Applies an offset only when Reduce Motion is off. Reduce Motion users
    /// still get the opacity transition, just without the translation.
    @ViewBuilder
    func motionOffset(y: CGFloat, reduceMotion: Bool) -> some View {
        if reduceMotion {
            self
        } else {
            offset(y: y)
        }
    }

    /// Applies a scale only when Reduce Motion is off.
    @ViewBuilder
    func motionScale(_ scale: CGFloat, reduceMotion: Bool) -> some View {
        if reduceMotion {
            self
        } else {
            scaleEffect(scale)
        }
    }
}
