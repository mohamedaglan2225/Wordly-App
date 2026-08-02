import SwiftUI

/// One of the three self-assessment actions in the reveal panel.
///
/// Each carries a distinct SF Symbol as well as a distinct colour so the
/// options remain distinguishable without colour.
struct AssessmentButton: View {
    let title: String
    let systemImage: String
    let tint: Color
    var isActive: Bool = false
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            VStack(spacing: WordlySpacing.xxs + 2) {
                Image(systemName: systemImage)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(tint)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(isActive ? WordlyColor.textPrimary : WordlyColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, WordlySpacing.sm)
            .frame(minHeight: 60)
            .background(
                RoundedRectangle(cornerRadius: WordlyRadius.lg, style: .continuous)
                    .fill(isActive ? tint.opacity(0.16) : WordlyColor.surfaceRaised)
            )
            .overlay(
                RoundedRectangle(cornerRadius: WordlyRadius.lg, style: .continuous)
                    .strokeBorder(isActive ? tint : WordlyColor.border, lineWidth: 1)
            )
        }
        .buttonStyle(.wordlyPress)
        .animation(WordlyMotion.resolve(.selection, reduceMotion: reduceMotion), value: isActive)
        .accessibilityLabel(title)
        .accessibilityAddTraits(isActive ? [.isButton, .isSelected] : .isButton)
    }
}

#Preview {
    HStack(spacing: WordlySpacing.xs) {
        AssessmentButton(title: "I knew it", systemImage: "checkmark.circle", tint: WordlyColor.success, isActive: true) {}
        AssessmentButton(title: "Still learning", systemImage: "arrow.triangle.2.circlepath", tint: WordlyColor.warning) {}
        AssessmentButton(title: "Save for review", systemImage: "bookmark", tint: WordlyColor.accent) {}
    }
    .padding()
    .background(WordlyColor.surface)
}
