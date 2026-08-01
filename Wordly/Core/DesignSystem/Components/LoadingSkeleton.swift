import SwiftUI

/// Loading placeholder that mirrors the real word layout — part of speech,
/// hero word, phonetic, reveal prompt — so the screen does not visibly
/// re-flow once the data arrives.
struct LoadingSkeleton: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shimmer = false

    var body: some View {
        VStack(spacing: 0) {
            // Header row
            HStack {
                bar(width: 66, height: 16)
                Spacer()
                bar(width: 84, height: 13)
                Circle()
                    .fill(WordlyColor.surfaceRaised)
                    .frame(width: 44, height: 44)
            }
            .padding(.horizontal, WordlySpacing.screenGutter)
            .padding(.bottom, WordlySpacing.sm)

            bar(width: nil, height: 3)
                .padding(.horizontal, WordlySpacing.screenGutter)

            Spacer()

            VStack(spacing: WordlySpacing.md) {
                bar(width: 96, height: 12)
                bar(width: 236, height: 52)
                bar(width: 148, height: 16)
            }

            Spacer()

            VStack(spacing: WordlySpacing.sm) {
                bar(width: 178, height: 16)
                bar(width: 196, height: 46, radius: 23)
            }
            .padding(.bottom, WordlySpacing.xxl)
        }
        .padding(.top, WordlySpacing.md)
        .opacity(shimmer ? 0.95 : 0.55)
        .animation(
            reduceMotion ? nil : .easeInOut(duration: 0.85).repeatForever(autoreverses: true),
            value: shimmer
        )
        .onAppear { shimmer = true }
        .accessibilityElement()
        .accessibilityLabel("Loading today's words")
        .accessibilityAddTraits(.updatesFrequently)
    }

    private func bar(width: CGFloat?, height: CGFloat, radius: CGFloat = WordlyRadius.sm) -> some View {
        RoundedRectangle(cornerRadius: radius, style: .continuous)
            .fill(WordlyColor.surfaceRaised)
            .frame(width: width, height: height)
            .frame(maxWidth: width == nil ? .infinity : nil)
    }
}

#Preview {
    ZStack {
        AtmosphereBackground(theme: .violet)
        LoadingSkeleton()
    }
}
