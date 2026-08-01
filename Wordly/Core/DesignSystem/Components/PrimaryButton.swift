import SwiftUI

/// Full-width filled call to action.
struct PrimaryButton: View {
    let title: String
    var isEnabled: Bool = true
    var accessibilityHintWhenDisabled: String?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(isEnabled ? WordlyColor.onAccent : WordlyColor.textDisabled)
                .multilineTextAlignment(.center)
                // Grows rather than truncating at accessibility text sizes.
                .lineLimit(3)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, WordlySpacing.md)
                .padding(.vertical, WordlySpacing.sm)
                .frame(maxWidth: .infinity)
                .frame(minHeight: 56)
                .background(
                    RoundedRectangle(cornerRadius: WordlyRadius.lg, style: .continuous)
                        .fill(isEnabled ? WordlyColor.accentStrong : WordlyColor.surfaceHigh)
                )
                .wordlyShadow(
                    isEnabled
                        ? WordlyShadow.accentGlow
                        : WordlyShadow.Style(color: .clear, radius: 0, y: 0)
                )
        }
        .buttonStyle(.wordlyPress)
        .disabled(!isEnabled)
        .animation(.selection, value: isEnabled)
        .accessibilityHint(isEnabled ? "" : (accessibilityHintWhenDisabled ?? ""))
    }
}

#Preview {
    VStack(spacing: WordlySpacing.md) {
        PrimaryButton(title: "Get Started") {}
        PrimaryButton(
            title: "Continue",
            isEnabled: false,
            accessibilityHintWhenDisabled: "Select at least one goal to continue"
        ) {}
    }
    .padding()
    .background(WordlyColor.background)
}
