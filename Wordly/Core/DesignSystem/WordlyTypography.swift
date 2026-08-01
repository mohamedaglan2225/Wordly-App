import SwiftUI

/// Typography tokens.
///
/// The Figma file specifies Fraunces (display serif) and Outfit (body sans).
/// Neither can legally be bundled here, so the app uses the native equivalents:
/// **New York** for editorial display type (`design: .serif`) and **SF Pro** for
/// UI and body copy. Body copy uses semantic text styles so Dynamic Type works
/// for free; display sizes are declared here and scaled with `@ScaledMetric`.
enum WordlyTypography {

    /// Base point sizes for the New York editorial display face.
    /// Views scale these with `@ScaledMetric` so they still track Dynamic Type.
    enum DisplaySize {
        /// "Wordly" brand mark in the feed header.
        static let brand: CGFloat = 19
        /// The "W" monogram on the welcome screen.
        static let monogram: CGFloat = 62
        /// Welcome headline.
        static let welcome: CGFloat = 31
        /// Onboarding step headings.
        static let heading: CGFloat = 28
        /// Completion headline.
        static let completion: CGFloat = 29
        /// The hero vocabulary word.
        static let word: CGFloat = 56
        /// The hero vocabulary word when it is long enough to need two lines.
        static let wordLong: CGFloat = 40
    }

    /// New York editorial serif.
    static func display(_ size: CGFloat, weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .serif)
    }

    /// The uppercase part-of-speech micro label — 11pt bold, wide tracking.
    static let microLabel = Font.system(size: 11, weight: .bold)

    /// Tracking applied to `microLabel`.
    static let microLabelTracking: CGFloat = 1.8

    /// Tracking applied to phonetic spellings.
    static let phoneticTracking: CGFloat = 0.7

    /// Chooses a display size for a vocabulary word based on its length so that
    /// long words wrap to two readable lines instead of shrinking to nothing.
    static func wordDisplaySize(for word: String) -> CGFloat {
        word.count >= 11 ? DisplaySize.wordLong : DisplaySize.word
    }
}
