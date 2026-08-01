import SwiftUI

/// Low-emphasis text action. Used for "Continue without interests" so that the
/// optional path never competes with the primary call to action.
struct SecondaryButton: View {
    let title: String
    var systemImage: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: WordlySpacing.xs) {
                Text(title)
                    .multilineTextAlignment(.center)
                    // Wraps instead of truncating at accessibility text sizes.
                    .fixedSize(horizontal: false, vertical: true)
                if let systemImage {
                    Image(systemName: systemImage)
                        .imageScale(.small)
                }
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(WordlyColor.textSecondary)
            .padding(.horizontal, WordlySpacing.md)
            .padding(.vertical, WordlySpacing.xs)
            .minimumTouchTarget()
        }
        .buttonStyle(.wordlyPress)
    }
}

/// Bordered pill action — used for "Next word" inside the reveal panel.
struct TertiaryPillButton: View {
    let title: String
    var systemImage: String?
    var tint: Color = WordlyColor.accent
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: WordlySpacing.xs) {
                Text(title)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(WordlyColor.textPrimary)
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(tint)
                }
            }
            .padding(.horizontal, WordlySpacing.lg)
            .frame(minHeight: 44)
            .background(
                Capsule().fill(WordlyColor.surfaceRaised)
            )
            .overlay(
                Capsule().strokeBorder(WordlyColor.border, lineWidth: 1)
            )
        }
        .buttonStyle(.wordlyPress)
    }
}

#Preview {
    VStack(spacing: WordlySpacing.lg) {
        SecondaryButton(title: "Continue without interests", systemImage: "arrow.right") {}
        TertiaryPillButton(title: "Next word", systemImage: "arrow.right") {}
    }
    .padding()
    .background(WordlyColor.background)
}
