import SwiftUI

/// Circular back affordance used in the onboarding header.
struct BackButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "chevron.left")
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(WordlyColor.textSecondary)
                .frame(width: 44, height: 44)
                .background(Circle().fill(WordlyColor.surfaceRaised))
                .overlay(Circle().strokeBorder(WordlyColor.border, lineWidth: 1))
        }
        .buttonStyle(.wordlyPressCompact)
        .accessibilityLabel("Go back")
        .accessibilityIdentifier(AccessibilityID.onboardingBack)
    }
}

#Preview {
    BackButton {}
        .padding()
        .background(WordlyColor.background)
}
