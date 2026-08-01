import SwiftUI

/// Shared layout for the empty and error states.
private struct StatusStateLayout<Action: View>: View {
    let systemImage: String
    let title: String
    let message: String
    let iconTint: Color
    @ViewBuilder let action: () -> Action

    var body: some View {
        VStack(spacing: WordlySpacing.lg) {
            ZStack {
                Circle()
                    .fill(WordlyColor.surfaceRaised)
                    .frame(width: 88, height: 88)
                Circle()
                    .strokeBorder(WordlyColor.border, lineWidth: 1)
                    .frame(width: 88, height: 88)
                Image(systemName: systemImage)
                    .font(.system(size: 30, weight: .light))
                    .foregroundStyle(iconTint)
            }
            .accessibilityHidden(true)

            VStack(spacing: WordlySpacing.xs) {
                Text(title)
                    .font(WordlyTypography.display(23))
                    .foregroundStyle(WordlyColor.textPrimary)
                    .multilineTextAlignment(.center)

                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(WordlyColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            action()
        }
        .padding(.horizontal, WordlySpacing.xxl)
        .frame(maxWidth: 420)
    }
}

/// Shown when the repository succeeds but returns no words.
struct EmptyStateView: View {
    let onReload: () -> Void

    var body: some View {
        StatusStateLayout(
            systemImage: "book.closed",
            title: "No words today",
            message: "There are no vocabulary words available right now. Reload to check again.",
            iconTint: WordlyColor.textSecondary
        ) {
            TertiaryPillButton(title: "Reload", systemImage: "arrow.clockwise", action: onReload)
                .accessibilityIdentifier(AccessibilityID.reloadButton)
        }
    }
}

/// Shown when loading fails. The copy stays calm and never surfaces the
/// underlying error — that goes to the console log instead.
struct ErrorStateView: View {
    let onRetry: () -> Void

    var body: some View {
        StatusStateLayout(
            systemImage: "exclamationmark.triangle",
            title: "We couldn't load your words",
            message: "Something went wrong while preparing today's set. Your saved words are safe.",
            iconTint: WordlyColor.warning
        ) {
            TertiaryPillButton(title: "Try again", systemImage: "arrow.clockwise", action: onRetry)
                .accessibilityIdentifier(AccessibilityID.retryButton)
        }
    }
}

#Preview("Empty") {
    ZStack {
        AtmosphereBackground(theme: .graphite)
        EmptyStateView {}
    }
}

#Preview("Error") {
    ZStack {
        AtmosphereBackground(theme: .warm)
        ErrorStateView {}
    }
}
