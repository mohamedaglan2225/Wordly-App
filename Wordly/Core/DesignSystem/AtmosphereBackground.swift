import SwiftUI

/// The dark canvas plus a single radial glow tinted by the active atmosphere.
///
/// Deliberately cheap: one solid fill, one radial gradient and one soft blurred
/// ellipse. It crossfades between words instead of running a continuous effect.
struct AtmosphereBackground: View {
    let theme: AtmosphereTheme

    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            WordlyColor.background

            GeometryReader { proxy in
                let size = proxy.size
                let maxEdge = max(size.width, size.height)

                RadialGradient(
                    colors: [theme.tint.opacity(glowOpacity), .clear],
                    center: theme.glowAnchor,
                    startRadius: 0,
                    endRadius: maxEdge * 0.62
                )

                // A second, very soft accent bloom low on the screen keeps the
                // lower half of the page from reading as flat black.
                Ellipse()
                    .fill(theme.tint.opacity(glowOpacity * 0.55))
                    .frame(width: maxEdge * 0.9, height: maxEdge * 0.45)
                    .blur(radius: 90)
                    .offset(x: size.width * 0.25, y: size.height * 0.72)
                    .allowsHitTesting(false)
            }
            .ignoresSafeArea()
        }
        .animation(WordlyMotion.resolve(.atmosphere, reduceMotion: reduceMotion), value: theme)
        .accessibilityHidden(true)
    }

    /// Reduce Transparency users get an almost flat background so text sits on
    /// a predictable, fully opaque field.
    private var glowOpacity: Double {
        reduceTransparency ? theme.glowOpacity * 0.35 : theme.glowOpacity
    }
}

#Preview {
    AtmosphereBackground(theme: .violet)
}
