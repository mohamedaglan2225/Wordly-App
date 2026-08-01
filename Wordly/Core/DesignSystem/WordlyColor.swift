import SwiftUI

/// Semantic color tokens for the Wordly design system.
///
/// Values come from the Figma design tokens. Three text tokens are deliberately
/// lightened relative to the Figma source so that supporting copy, phonetics and
/// progress labels clear WCAG AA (4.5:1) against the near-black background —
/// the Figma values measured around 3:1. The dark, premium identity is preserved.
enum WordlyColor {

    // MARK: Surfaces

    /// App background. Figma `--color-bg`.
    static let background = Color(hex: 0x0B0B11)
    /// Primary surface — the reveal panel and onboarding canvas. Figma `--color-surface`.
    static let surface = Color(hex: 0x121219)
    /// Elevated cards, chips and icon buttons. Figma `--color-surface-raised`.
    static let surfaceRaised = Color(hex: 0x191922)
    /// Highest elevation — toasts and disabled buttons. Figma `--color-surface-high`.
    static let surfaceHigh = Color(hex: 0x21212E)

    // MARK: Lines

    /// Hairline borders. Figma `--color-border`.
    static let border = Color(hex: 0x282838)
    /// Very subtle dividers and progress track. Figma `--color-border-subtle`.
    static let borderSubtle = Color(hex: 0x2A2A38)

    // MARK: Accent

    /// Brand accent used for tints, borders, glows and icons on dark surfaces.
    static let accent = Color(hex: 0x7C6FFF)
    /// Slightly deeper accent used behind white text so filled controls reach 4.7:1.
    static let accentStrong = Color(hex: 0x6B5CF6)
    /// Translucent accent wash for selected cards and active icon buttons.
    static let accentDim = Color(hex: 0x7C6FFF, opacity: 0.16)
    /// Accent glow used in shadows beneath primary controls.
    static let accentGlow = Color(hex: 0x7C6FFF, opacity: 0.30)

    // MARK: Text

    /// High-contrast text — 15.5:1 on `background`.
    static let textPrimary = Color(hex: 0xEEEDF6)
    /// Supporting copy — 9.4:1 on `background` (Figma value raised for contrast).
    static let textSecondary = Color(hex: 0xB4B2CC)
    /// Tertiary text, hints and phonetics — 5.7:1 on `background` (raised for contrast).
    static let textMuted = Color(hex: 0x8B88A6)
    /// Text on filled accent surfaces.
    static let onAccent = Color.white
    /// Text inside a disabled control — 4.6:1 on `surfaceHigh`.
    static let textDisabled = Color(hex: 0x8F8CAB)

    // MARK: Status

    /// "I knew it" assessment.
    static let success = Color(hex: 0x5FE39B)
    /// "Still learning" assessment.
    static let warning = Color(hex: 0xFBBF24)
}
