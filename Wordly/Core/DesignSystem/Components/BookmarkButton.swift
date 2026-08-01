import SwiftUI

/// Circular bookmark toggle with a short bounce and an icon fill transition.
struct BookmarkButton: View {
    let isSaved: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bounce = false

    var body: some View {
        Button {
            action()
            guard !reduceMotion else { return }
            bounce = true
            withAnimation(.bookmarkBounce) { bounce = false }
        } label: {
            Image(systemName: isSaved ? "bookmark.fill" : "bookmark")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(isSaved ? WordlyColor.accent : WordlyColor.textSecondary)
                .scaleEffect(bounce ? 1.22 : 1)
                .frame(width: 44, height: 44)
                .background(
                    Circle().fill(isSaved ? WordlyColor.accentDim : WordlyColor.surfaceRaised)
                )
                .overlay(
                    Circle().strokeBorder(
                        isSaved ? WordlyColor.accent : WordlyColor.border,
                        lineWidth: 1
                    )
                )
                .contentTransition(.symbolEffect(.replace))
        }
        .buttonStyle(.wordlyPressCompact)
        .animation(WordlyMotion.resolve(.selection, reduceMotion: reduceMotion), value: isSaved)
        .accessibilityLabel(isSaved ? "Remove from your collection" : "Save to your collection")
        .accessibilityAddTraits(isSaved ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(AccessibilityID.bookmarkButton)
    }
}

#Preview {
    HStack(spacing: WordlySpacing.md) {
        BookmarkButton(isSaved: false) {}
        BookmarkButton(isSaved: true) {}
    }
    .padding()
    .background(WordlyColor.background)
}
