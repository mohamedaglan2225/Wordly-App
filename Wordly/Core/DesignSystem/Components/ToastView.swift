import SwiftUI

/// A transient confirmation message.
///
/// The toast is anchored below the feed header — never over the reveal prompt
/// or the reveal button — and never takes touches.
struct ToastView: View {
    let message: String
    var systemImage: String = "bookmark.fill"

    var body: some View {
        HStack(spacing: WordlySpacing.xs) {
            Image(systemName: systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(WordlyColor.accent)
            Text(message)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(WordlyColor.textPrimary)
        }
        .padding(.horizontal, WordlySpacing.md)
        .padding(.vertical, WordlySpacing.sm)
        .background(
            Capsule().fill(WordlyColor.surfaceHigh)
        )
        .overlay(
            Capsule().strokeBorder(WordlyColor.border, lineWidth: 1)
        )
        .wordlyShadow(WordlyShadow.toast)
        .allowsHitTesting(false)
        .accessibilityIdentifier(AccessibilityID.toast)
    }
}

/// Drives a single toast at a time, replacing rather than stacking when the
/// user taps repeatedly.
@Observable
final class ToastPresenter {
    private(set) var message: String?

    private var dismissTask: Task<Void, Never>?
    private let duration: Duration

    init(duration: Duration = .milliseconds(1800)) {
        self.duration = duration
    }

    /// Shows `message`, cancelling any toast already on screen so rapid taps
    /// never produce a stack of duplicates.
    func show(_ message: String) {
        dismissTask?.cancel()
        self.message = message
        dismissTask = Task { [duration] in
            try? await Task.sleep(for: duration)
            guard !Task.isCancelled else { return }
            self.message = nil
        }
    }

    deinit {
        dismissTask?.cancel()
    }
}

#Preview {
    ToastView(message: "Saved to your collection")
        .padding()
        .background(WordlyColor.background)
}
