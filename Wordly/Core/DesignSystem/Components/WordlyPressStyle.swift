import SwiftUI

/// Shared press behaviour: an immediate 0.97 scale on touch-down, suppressed
/// when Reduce Motion is enabled.
struct WordlyPressStyle: ButtonStyle {
    var pressedScale: CGFloat = 0.97

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .motionScale(configuration.isPressed ? pressedScale : 1, reduceMotion: reduceMotion)
            .opacity(configuration.isPressed ? 0.92 : 1)
            .animation(.easeOut(duration: 0.10), value: configuration.isPressed)
    }
}

extension ButtonStyle where Self == WordlyPressStyle {
    /// Press feedback for cards and large controls.
    static var wordlyPress: WordlyPressStyle { WordlyPressStyle() }
    /// Slightly deeper press feedback for small controls such as icon buttons.
    static var wordlyPressCompact: WordlyPressStyle { WordlyPressStyle(pressedScale: 0.93) }
}
