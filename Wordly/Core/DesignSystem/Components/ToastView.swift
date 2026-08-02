import SwiftUI

/// A transient message.
///
/// The toast is anchored below the feed header — never over the reveal prompt
/// or the reveal button — and never takes touches. VoiceOver is told about it
/// separately, by the feed posting an announcement when the message changes;
/// a control that cannot be focused would otherwise go unheard.
struct ToastView: View {
    let toast: ToastPresenter.Toast

    var body: some View {
        HStack(spacing: WordlySpacing.xs) {
            Image(systemName: toast.systemImage)
                .font(.caption.weight(.semibold))
                .foregroundStyle(toast.isError ? WordlyColor.warning : WordlyColor.accent)
            Text(toast.message)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(WordlyColor.textPrimary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, WordlySpacing.md)
        .padding(.vertical, WordlySpacing.sm)
        .background(
            Capsule().fill(WordlyColor.surfaceHigh)
        )
        .overlay(
            Capsule().strokeBorder(toast.isError ? WordlyColor.warning : WordlyColor.border, lineWidth: 1)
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

    /// One message and how it should read.
    struct Toast: Equatable, Sendable {
        var message: String
        var isError: Bool = false

        var systemImage: String {
            isError ? "exclamationmark.triangle.fill" : "bookmark.fill"
        }
    }

    private(set) var toast: Toast?

    private var dismissTask: Task<Void, Never>?
    private let duration: Duration
    /// A failure is worth a longer read than a confirmation.
    private let errorDuration: Duration

    init(duration: Duration = .milliseconds(1800), errorDuration: Duration = .milliseconds(2600)) {
        self.duration = duration
        self.errorDuration = errorDuration
    }

    /// Shows `message`, cancelling any toast already on screen so rapid taps
    /// never produce a stack of duplicates.
    func show(_ message: String, isError: Bool = false) {
        dismissTask?.cancel()
        toast = Toast(message: message, isError: isError)

        let lifetime = isError ? errorDuration : duration
        dismissTask = Task { [lifetime] in
            try? await Task.sleep(for: lifetime)
            guard !Task.isCancelled else { return }
            self.toast = nil
        }
    }

    deinit {
        dismissTask?.cancel()
    }
}

#Preview {
    VStack(spacing: WordlySpacing.md) {
        ToastView(toast: .init(message: "Saved for review"))
        ToastView(toast: .init(message: "Your progress could not be saved.", isError: true))
    }
    .padding()
    .background(WordlyColor.background)
}
