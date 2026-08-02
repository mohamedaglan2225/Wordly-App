import SwiftUI

/// Spacing scale — 4pt base unit, matching the Figma spacing tokens.
enum WordlySpacing {
    static let xxs: CGFloat = 4
    static let xs: CGFloat = 8
    static let sm: CGFloat = 12
    static let md: CGFloat = 16
    static let lg: CGFloat = 20
    static let xl: CGFloat = 24
    static let xxl: CGFloat = 32

    /// Standard horizontal screen gutter.
    static let screenGutter: CGFloat = 24

    /// First-frame estimate of the floating vocabulary-feed header's height.
    ///
    /// The header is drawn over the pages rather than insetting the scroll
    /// view, so each page has to reserve room for it. The real height is
    /// measured at runtime — this value is only what the first layout pass uses
    /// before that measurement arrives.
    static let feedHeaderEstimate: CGFloat = 80
}

/// Corner radius tokens.
enum WordlyRadius {
    /// Subtle details.
    static let sm: CGFloat = 8
    /// Example quote block, badges.
    static let md: CGFloat = 12
    /// Selection cards and primary buttons.
    static let lg: CGFloat = 16
    /// Icon buttons and small pills.
    static let xl: CGFloat = 22
    /// Reveal panel (top corners only).
    static let xxl: CGFloat = 28
}

/// Shadow tokens.
enum WordlyShadow {
    struct Style {
        let color: Color
        let radius: CGFloat
        let y: CGFloat
    }

    /// Glow beneath enabled primary controls.
    static let accentGlow = Style(color: WordlyColor.accentGlow, radius: 12, y: 4)
    /// Soft lift beneath the reveal panel.
    static let panel = Style(color: .black.opacity(0.45), radius: 20, y: -8)
    /// Lift beneath the toast.
    static let toast = Style(color: .black.opacity(0.5), radius: 16, y: 4)
}

extension View {
    /// Applies a design-system shadow token.
    func wordlyShadow(_ style: WordlyShadow.Style) -> some View {
        shadow(color: style.color, radius: style.radius, x: 0, y: style.y)
    }

    /// Guarantees the HIG minimum 44×44pt touch target without changing visual size.
    func minimumTouchTarget() -> some View {
        frame(minWidth: 44, minHeight: 44)
            .contentShape(Rectangle())
    }
}
