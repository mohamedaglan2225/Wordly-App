import SwiftUI

/// "Listen" pill with an animated waveform while speech is playing.
struct AudioButton: View {
    let isSpeaking: Bool
    let tint: Color
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            HStack(spacing: WordlySpacing.xs) {
                Image(systemName: "speaker.wave.2.fill")
                    .font(.caption)
                    .foregroundStyle(isSpeaking ? tint : WordlyColor.textSecondary)

                WaveformView(isAnimating: isSpeaking && !reduceMotion, tint: isSpeaking ? tint : WordlyColor.textMuted)

                Text(isSpeaking ? "Playing" : "Listen")
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(isSpeaking ? tint : WordlyColor.textSecondary)
            }
            .padding(.horizontal, WordlySpacing.md)
            .frame(minHeight: 44)
            .background(
                Capsule().fill(isSpeaking ? WordlyColor.accentDim : WordlyColor.surfaceRaised)
            )
            .overlay(
                Capsule().strokeBorder(isSpeaking ? tint : WordlyColor.border, lineWidth: 1)
            )
        }
        .buttonStyle(.wordlyPress)
        .animation(WordlyMotion.resolve(.selection, reduceMotion: reduceMotion), value: isSpeaking)
        .accessibilityLabel("Listen to pronunciation")
        .accessibilityHint("Speaks the word aloud")
        .accessibilityValue(isSpeaking ? "Playing" : "")
        .accessibilityIdentifier(AccessibilityID.listenButton)
    }
}

/// Three bars that pulse while speech is playing. Static bars when idle or
/// when Reduce Motion is on, so the control never becomes a moving distraction.
private struct WaveformView: View {
    let isAnimating: Bool
    let tint: Color

    private let barHeights: [CGFloat] = [10, 14, 10]
    private let delays: [Double] = [0, 0.14, 0.28]

    @State private var phase = false

    var body: some View {
        HStack(spacing: 2.5) {
            ForEach(Array(barHeights.enumerated()), id: \.offset) { index, height in
                Capsule()
                    .fill(tint)
                    .frame(width: 2.5, height: height)
                    .scaleEffect(y: isAnimating && phase ? 1 : 0.34, anchor: .center)
                    .animation(
                        isAnimating
                            ? .easeInOut(duration: 0.31).repeatForever(autoreverses: true).delay(delays[index])
                            : .easeOut(duration: 0.18),
                        value: phase
                    )
            }
        }
        .frame(height: 14)
        .onChange(of: isAnimating) { _, newValue in
            phase = newValue
        }
        .onAppear { phase = isAnimating }
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: WordlySpacing.md) {
        AudioButton(isSpeaking: false, tint: AtmosphereTheme.warm.tint) {}
        AudioButton(isSpeaking: true, tint: AtmosphereTheme.warm.tint) {}
    }
    .padding()
    .background(WordlyColor.background)
}
