import SwiftUI

/// Fixed chrome above the feed: brand, daily progress and the bookmark toggle.
struct WordHeader: View {
    let progressText: String
    let progressFraction: Double
    let tint: Color
    let isSaved: Bool
    let onToggleSaved: () -> Void

    @ScaledMetric(relativeTo: .headline) private var brandSize = WordlyTypography.DisplaySize.brand

    /// The wordmark is decorative chrome, not content, so it is capped rather
    /// than allowed to grow until it wraps and crowds out the progress label.
    private var clampedBrandSize: CGFloat {
        min(brandSize, WordlyTypography.DisplaySize.brand * 1.35)
    }

    var body: some View {
        VStack(spacing: WordlySpacing.sm) {
            HStack(spacing: WordlySpacing.sm) {
                Text("Wordly")
                    .font(WordlyTypography.display(clampedBrandSize, weight: .light))
                    .italic()
                    .foregroundStyle(WordlyColor.textSecondary)
                    .lineLimit(1)
                    .fixedSize()
                    .accessibilityAddTraits(.isHeader)

                Spacer(minLength: WordlySpacing.xs)

                Text(progressText)
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(WordlyColor.textMuted)
                    // Wraps rather than truncating: the daily count is the one
                    // piece of state the header actually carries.
                    .lineLimit(2)
                    .multilineTextAlignment(.trailing)
                    .minimumScaleFactor(0.7)
                    .accessibilityLabel("Daily progress: \(progressText)")
                    .accessibilityIdentifier(AccessibilityID.progressLabel)

                BookmarkButton(isSaved: isSaved, action: onToggleSaved)
            }

            DailyProgressBar(progress: progressFraction, tint: tint)
        }
        .padding(.horizontal, WordlySpacing.screenGutter)
        .padding(.top, WordlySpacing.xs)
        .padding(.bottom, WordlySpacing.sm)
    }
}

#Preview {
    ZStack(alignment: .top) {
        AtmosphereBackground(theme: .warm)
        WordHeader(
            progressText: "Today · 2 of 6",
            progressFraction: 0.33,
            tint: AtmosphereTheme.warm.tint,
            isSaved: false
        ) {}
    }
    .preferredColorScheme(.dark)
}
