import SwiftUI

/// Onboarding step dots. The active dot widens to a pill rather than only
/// changing colour.
struct StepDotsIndicator: View {
    let total: Int
    let current: Int

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(spacing: WordlySpacing.xxs + 2) {
            ForEach(0..<total, id: \.self) { index in
                Capsule()
                    .fill(index == current ? WordlyColor.accent : WordlyColor.border)
                    .frame(width: index == current ? 20 : 6, height: 6)
            }
        }
        .animation(WordlyMotion.resolve(.stepDot, reduceMotion: reduceMotion), value: current)
        .accessibilityElement()
        .accessibilityLabel("Step \(current + 1) of \(total)")
    }
}

/// The daily-set progress bar in the vocabulary feed.
struct DailyProgressBar: View {
    /// 0...1
    let progress: Double
    let tint: Color

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule()
                    .fill(WordlyColor.borderSubtle)
                Capsule()
                    .fill(tint)
                    .frame(width: max(0, min(1, progress)) * proxy.size.width)
            }
        }
        .frame(height: 3)
        .animation(WordlyMotion.resolve(.progressBar, reduceMotion: reduceMotion), value: progress)
        .accessibilityHidden(true)
    }
}

#Preview {
    VStack(spacing: WordlySpacing.xxl) {
        StepDotsIndicator(total: 3, current: 1)
        DailyProgressBar(progress: 0.5, tint: AtmosphereTheme.warm.tint)
            .padding(.horizontal)
    }
    .padding()
    .background(WordlyColor.background)
}
