import SwiftUI

/// Pill-shaped multi-select chip.
///
/// Selection shows a leading checkmark in addition to the fill change, so the
/// state survives greyscale and colour-blind viewing.
struct InterestChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            HStack(spacing: WordlySpacing.xxs + 2) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(WordlyColor.onAccent)
                        .transition(.scale.combined(with: .opacity))
                }
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(isSelected ? WordlyColor.onAccent : WordlyColor.textSecondary)
                    .multilineTextAlignment(.leading)
                    // At accessibility text sizes a single topic can be wider
                    // than the screen; wrapping keeps the chip on-screen and
                    // tappable rather than running off the trailing edge.
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.horizontal, WordlySpacing.md)
            .padding(.vertical, WordlySpacing.xxs)
            .frame(minHeight: 44)
            .background(
                Capsule().fill(isSelected ? WordlyColor.accentStrong : WordlyColor.surfaceRaised)
            )
            .overlay(
                Capsule().strokeBorder(
                    isSelected ? WordlyColor.accent : WordlyColor.border,
                    lineWidth: 1.5
                )
            )
        }
        .buttonStyle(.wordlyPress)
        .animation(WordlyMotion.resolve(.selection, reduceMotion: reduceMotion), value: isSelected)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(isSelected ? "Double tap to remove this interest" : "Double tap to add this interest")
    }
}

#Preview {
    HStack {
        InterestChip(title: "Business", isSelected: false) {}
        InterestChip(title: "Technology", isSelected: true) {}
    }
    .padding()
    .background(WordlyColor.background)
}
