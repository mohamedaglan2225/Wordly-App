import SwiftUI
import XCTest
@testable import Wordly

/// Guards the design-system rules that are easy to regress silently:
/// text/background contrast and the responsive hero-word sizing.
final class DesignSystemTests: XCTestCase {

    // MARK: Contrast

    func testBodyAndSupportingTextClearWCAGAAAgainstTheBackground() {
        let background = WordlyColor.background

        for (name, color) in [
            ("textPrimary", WordlyColor.textPrimary),
            ("textSecondary", WordlyColor.textSecondary),
            ("textMuted", WordlyColor.textMuted),
        ] {
            let ratio = contrastRatio(color, background)
            XCTAssertGreaterThanOrEqual(
                ratio, 4.5,
                "\(name) is \(String(format: "%.2f", ratio)):1 against the app background; AA needs 4.5:1"
            )
        }
    }

    func testWhiteTextOnTheFilledAccentClearsWCAGAA() {
        let ratio = contrastRatio(WordlyColor.onAccent, WordlyColor.accentStrong)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Primary button label is \(String(format: "%.2f", ratio)):1")
    }

    func testDisabledButtonLabelStaysLegible() {
        let ratio = contrastRatio(WordlyColor.textDisabled, WordlyColor.surfaceHigh)
        XCTAssertGreaterThanOrEqual(ratio, 4.5, "Disabled label is \(String(format: "%.2f", ratio)):1")
    }

    func testEveryAtmosphereTintIsReadableOnTheDarkBackground() {
        for theme in AtmosphereTheme.allCases {
            let ratio = contrastRatio(theme.tint, WordlyColor.background)
            XCTAssertGreaterThanOrEqual(
                ratio, 4.5,
                "\(theme.displayName) tint is \(String(format: "%.2f", ratio)):1; it carries the part-of-speech label"
            )
        }
    }

    // MARK: Responsive typography

    func testLongWordsDropToTheSmallerDisplaySizeSoTheyCanWrap() {
        for short in ["Sonder", "Liminal", "Laconic", "Pellucid"] {
            XCTAssertEqual(
                WordlyTypography.wordDisplaySize(for: short),
                WordlyTypography.DisplaySize.word,
                "\(short) fits at the full display size"
            )
        }

        for long in ["Counterintuitive", "Incomprehensible", "Meticulousness"] {
            XCTAssertEqual(
                WordlyTypography.wordDisplaySize(for: long),
                WordlyTypography.DisplaySize.wordLong,
                "\(long) needs the reduced display size to wrap to two lines"
            )
        }
    }

    // MARK: Atmosphere fallback

    func testAtmosphereFallbackIsAKnownTheme() {
        XCTAssertTrue(AtmosphereTheme.allCases.contains(AtmosphereTheme.fallback))
    }

    // MARK: Reduce Motion
    //
    // These cover the resolution rule every animated view routes through.
    // Whether the *rendered* result feels right with Reduce Motion switched on
    // still needs a device or simulator with the setting enabled — a UI test
    // cannot toggle it.

    func testReduceMotionCollapsesEveryMotionTokenToTheSameShortCurve() {
        let reduced = Animation.easeOut(duration: WordlyMotion.reducedDuration)

        for token in [
            Animation.screen, .panelReveal, .wordEnter, .revealStagger, .selection,
            .completionRing, .bookmarkBounce, .stepDot, .atmosphere, .toast, .progressBar,
        ] {
            XCTAssertEqual(
                WordlyMotion.resolve(token, reduceMotion: true), reduced,
                "Every motion token has to collapse to the same short crossfade"
            )
            XCTAssertEqual(
                WordlyMotion.resolve(token, reduceMotion: false), token,
                "With Reduce Motion off the token must pass through untouched"
            )
        }
    }

    func testReduceMotionRemovesStaggerDelays() {
        for delay in [
            WordlyMotion.RevealDelay.definition, WordlyMotion.RevealDelay.example,
            WordlyMotion.RevealDelay.divider, WordlyMotion.RevealDelay.assessment,
            WordlyMotion.RevealDelay.footer,
        ] {
            XCTAssertGreaterThan(delay, 0, "The staggered sequence needs real delays when motion is allowed")
            XCTAssertEqual(
                WordlyMotion.resolve(delay: delay, reduceMotion: true), 0,
                "Reduce Motion shows the panel at once rather than marching content in"
            )
        }
    }

    // MARK: Helpers

    /// WCAG 2.1 relative luminance.
    private func relativeLuminance(_ color: Color) -> Double {
        #if canImport(UIKit)
        var red: CGFloat = 0, green: CGFloat = 0, blue: CGFloat = 0, alpha: CGFloat = 0
        UIColor(color).getRed(&red, green: &green, blue: &blue, alpha: &alpha)

        func linear(_ channel: CGFloat) -> Double {
            let value = Double(channel)
            return value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4)
        }

        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
        #else
        return 0
        #endif
    }

    private func contrastRatio(_ lhs: Color, _ rhs: Color) -> Double {
        let a = relativeLuminance(lhs)
        let b = relativeLuminance(rhs)
        let lighter = max(a, b)
        let darker = min(a, b)
        return (lighter + 0.05) / (darker + 0.05)
    }
}
