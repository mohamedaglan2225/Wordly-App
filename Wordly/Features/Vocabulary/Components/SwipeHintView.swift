import SwiftUI

/// First-use-only hint telling the user the feed scrolls vertically.
///
/// Disappears for good after the first completed swipe.
struct SwipeHintView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isFloating = false

    var body: some View {
        HStack(spacing: WordlySpacing.xs) {
            Image(systemName: "chevron.up")
                .font(.caption.weight(.semibold))
                .foregroundStyle(WordlyColor.textMuted)
                .offset(y: isFloating ? -3 : 3)
                .animation(
                    reduceMotion
                        ? nil
                        : .easeInOut(duration: 0.85).repeatForever(autoreverses: true),
                    value: isFloating
                )

            Text("Swipe up for the next word")
                .font(.footnote)
                .foregroundStyle(WordlyColor.textMuted)
        }
        .padding(.horizontal, WordlySpacing.sm)
        .frame(minHeight: 32)
        .onAppear { isFloating = true }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Swipe up for the next word")
    }
}

#Preview {
    ZStack {
        WordlyColor.background
        SwipeHintView()
    }
}
