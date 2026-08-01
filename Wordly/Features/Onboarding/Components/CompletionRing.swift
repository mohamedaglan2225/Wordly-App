import SwiftUI

/// The success ring, checkmark and sparkles.
///
/// The full sequence lands in about 0.85s. Sparkles are four small circles that
/// pop once and stop — not a running particle system.
struct CompletionRing: View {
    let isAnimating: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let size: CGFloat = 112
    private static let sparkleOffsets: [CGSize] = [
        CGSize(width: -44, height: -46),
        CGSize(width: 52, height: -30),
        CGSize(width: -34, height: 50),
        CGSize(width: 46, height: 44),
    ]
    private static let sparkleDelays: [Double] = [0.30, 0.38, 0.46, 0.42]

    var body: some View {
        ZStack {
            Circle()
                .stroke(WordlyColor.border, lineWidth: 1.5)

            Circle()
                .trim(from: 0, to: isAnimating ? 1 : 0)
                .stroke(
                    WordlyColor.accent,
                    style: StrokeStyle(lineWidth: 1.5, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(
                    WordlyMotion.resolve(.completionRing, reduceMotion: reduceMotion)
                        .delay(WordlyMotion.resolve(delay: 0.06, reduceMotion: reduceMotion)),
                    value: isAnimating
                )

            Image(systemName: "checkmark")
                .font(.system(size: 30, weight: .semibold))
                .foregroundStyle(WordlyColor.accent)
                .opacity(isAnimating ? 1 : 0)
                .motionScale(isAnimating ? 1 : 0.55, reduceMotion: reduceMotion)
                .animation(
                    WordlyMotion.resolve(
                        .spring(response: 0.34, dampingFraction: 0.55),
                        reduceMotion: reduceMotion
                    )
                    .delay(WordlyMotion.resolve(delay: 0.34, reduceMotion: reduceMotion)),
                    value: isAnimating
                )

            if !reduceMotion {
                sparkles
            }
        }
        .frame(width: Self.size, height: Self.size)
        .accessibilityHidden(true)
    }

    private var sparkles: some View {
        ForEach(Array(Self.sparkleOffsets.enumerated()), id: \.offset) { index, offset in
            Circle()
                .fill(WordlyColor.accent)
                .frame(width: 7, height: 7)
                .offset(offset)
                .scaleEffect(isAnimating ? 1 : 0)
                .opacity(isAnimating ? 0.85 : 0)
                .animation(
                    .spring(response: 0.30, dampingFraction: 0.5)
                        .delay(Self.sparkleDelays[index]),
                    value: isAnimating
                )
        }
    }
}

#Preview {
    CompletionRing(isAnimating: true)
        .padding()
        .background(WordlyColor.background)
}
