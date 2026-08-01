import SwiftUI

extension Color {
    /// Builds a color from a 24-bit RGB literal, e.g. `Color(hex: 0x7C6FFF)`.
    ///
    /// The design system is authored as hex tokens, so this keeps the token
    /// definitions readable and free of hand-converted floating point triples.
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
