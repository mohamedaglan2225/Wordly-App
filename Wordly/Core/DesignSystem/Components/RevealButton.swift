import SwiftUI

/// The pre-reveal prompt and its call to action.
struct RevealButton: View {
    let prompt: String
    let title: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: WordlySpacing.sm) {
                Text(prompt)
                    .font(.subheadline)
                    .foregroundStyle(WordlyColor.textSecondary)
                    .multilineTextAlignment(.center)
                    // Wraps rather than truncating at accessibility text sizes.
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: WordlySpacing.xs) {
                    Text(title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(WordlyColor.onAccent)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    Image(systemName: "plus")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(WordlyColor.onAccent.opacity(0.75))
                }
                .padding(.horizontal, WordlySpacing.lg)
                .frame(minHeight: 46)
                .background(Capsule().fill(WordlyColor.accentStrong))
                .wordlyShadow(WordlyShadow.accentGlow)
            }
        }
        .buttonStyle(.wordlyPress)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(title)
        .accessibilityHint(prompt)
        .accessibilityIdentifier(AccessibilityID.revealButton)
    }
}

#Preview {
    RevealButton(prompt: "Do you know this word?", title: "Reveal definition") {}
        .padding()
        .background(WordlyColor.background)
}
