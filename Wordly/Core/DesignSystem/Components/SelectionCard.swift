import SwiftUI

/// Onboarding selection card with a title and a supporting description.
///
/// The whole card is the tap target. Selection is communicated three ways —
/// a filled indicator, a glyph inside it, and a border colour change — so it
/// never depends on colour alone.
struct SelectionCard: View {
    /// Checkbox (multi-select) or radio (single-select) semantics.
    enum Style {
        case checkbox
        case radio
    }

    let title: String
    let description: String
    let isSelected: Bool
    var style: Style = .checkbox
    var isEnabled: Bool = true
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            HStack(alignment: .top, spacing: WordlySpacing.md) {
                indicator
                    .padding(.top, 2)

                VStack(alignment: .leading, spacing: WordlySpacing.xxs) {
                    Text(title)
                        .font(.body.weight(.medium))
                        .foregroundStyle(isSelected ? WordlyColor.textPrimary : WordlyColor.textSecondary)
                        .multilineTextAlignment(.leading)

                    Text(description)
                        .font(.footnote)
                        .foregroundStyle(WordlyColor.textMuted)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, WordlySpacing.lg)
            .padding(.vertical, WordlySpacing.md)
            .frame(minHeight: 72)
            .background(
                RoundedRectangle(cornerRadius: WordlyRadius.lg, style: .continuous)
                    .fill(isSelected ? WordlyColor.accentDim : WordlyColor.surfaceRaised)
            )
            .overlay(
                RoundedRectangle(cornerRadius: WordlyRadius.lg, style: .continuous)
                    .strokeBorder(
                        isSelected ? WordlyColor.accent : WordlyColor.border,
                        lineWidth: 1.5
                    )
            )
            .opacity(isEnabled ? 1 : 0.38)
        }
        .buttonStyle(.wordlyPress)
        .disabled(!isEnabled)
        .animation(WordlyMotion.resolve(.selection, reduceMotion: reduceMotion), value: isSelected)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityValue(description)
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityHint(isSelected ? "Double tap to deselect" : "Double tap to select")
    }

    @ViewBuilder
    private var indicator: some View {
        ZStack {
            indicatorShape
                .fill(isSelected ? WordlyColor.accent : Color.clear)
            indicatorShape
                .strokeBorder(isSelected ? WordlyColor.accent : WordlyColor.border, lineWidth: 1.5)

            if isSelected {
                Image(systemName: style == .radio ? "circle.fill" : "checkmark")
                    .font(.system(size: style == .radio ? 8 : 11, weight: .bold))
                    .foregroundStyle(WordlyColor.onAccent)
                    .transition(.opacity)
            }
        }
        .frame(width: 22, height: 22)
        .accessibilityHidden(true)
    }

    private var indicatorShape: AnyShapeStyleShape {
        AnyShapeStyleShape(isRounded: style == .radio)
    }
}

/// Small helper so the indicator can switch between a circle and a rounded
/// square without duplicating the fill / stroke stack.
private struct AnyShapeStyleShape: InsettableShape {
    let isRounded: Bool
    var insetAmount: CGFloat = 0

    func path(in rect: CGRect) -> Path {
        let inset = rect.insetBy(dx: insetAmount, dy: insetAmount)
        if isRounded {
            return Circle().path(in: inset)
        }
        return RoundedRectangle(cornerRadius: 6, style: .continuous).path(in: inset)
    }

    func inset(by amount: CGFloat) -> AnyShapeStyleShape {
        var copy = self
        copy.insetAmount += amount
        return copy
    }
}

#Preview {
    VStack(spacing: WordlySpacing.sm) {
        SelectionCard(
            title: "Daily conversations",
            description: "Speak naturally in everyday life",
            isSelected: true
        ) {}
        SelectionCard(
            title: "Career & professional growth",
            description: "Communicate confidently at work",
            isSelected: false
        ) {}
        SelectionCard(
            title: "Intermediate",
            description: "Nuanced language with varied expression.",
            isSelected: true,
            style: .radio
        ) {}
    }
    .padding()
    .background(WordlyColor.background)
}
