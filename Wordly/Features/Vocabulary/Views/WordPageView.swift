import SwiftUI

/// One full-screen page of the feed.
///
/// The word zone takes whatever height is left once the bottom surface — the
/// reveal prompt before, the definition panel after — has taken what it needs.
/// That is what keeps small screens, landscape and large accessibility text
/// sizes all laying out without clipping.
struct WordPageView: View {
    let word: VocabularyWord
    let isActive: Bool
    let isRevealed: Bool
    let showsSwipeHint: Bool
    let status: LearningStatus
    let isSpeaking: Bool
    let onReveal: () -> Void
    let onAssessment: (LearningStatus) -> Void
    let onListen: () -> Void
    let onNextWord: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// Accessibility text sizes get a taller ceiling, so the actions inside
    /// the panel need less scrolling to reach.
    private var panelHeightFraction: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? 0.82 : 0.72
    }

    var body: some View {
        GeometryReader { proxy in
            VStack(spacing: 0) {
                wordZone
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.horizontal, WordlySpacing.screenGutter)

                if isRevealed {
                    DefinitionPanel(
                        word: word,
                        status: status,
                        isSpeaking: isSpeaking,
                        onAssessment: onAssessment,
                        onListen: onListen,
                        onNextWord: onNextWord,
                        maxHeight: proxy.size.height * panelHeightFraction
                    )
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .move(edge: .bottom).combined(with: .opacity)
                    )
                } else {
                    revealZone
                        .padding(.horizontal, WordlySpacing.screenGutter)
                        .padding(.bottom, WordlySpacing.xl)
                        // Keeps the call to action clear of the home indicator
                        // on full-bleed pages; a no-op where there isn't one.
                        .safeAreaPadding(.bottom)
                        .transition(.opacity)
                }
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
            .animation(WordlyMotion.resolve(.panelReveal, reduceMotion: reduceMotion), value: isRevealed)
        }
        // Before the definition is revealed the only way onward is a swipe, and
        // a scroll gesture is not something VoiceOver or Switch Control users
        // can reach for. The rotor action gives them the same move without
        // adding a control to the screen.
        .accessibilityAction(named: Text("Next word"), onNextWord)
        // The incoming word settles with a restrained spring rather than
        // snapping into place.
        .motionScale(isActive ? 1 : 0.965, reduceMotion: reduceMotion)
        .opacity(isActive ? 1 : 0.45)
        .animation(WordlyMotion.resolve(.wordEnter, reduceMotion: reduceMotion), value: isActive)
    }

    // MARK: Word zone

    private var wordZone: some View {
        VStack(spacing: WordlySpacing.md) {
            Text(word.partOfSpeech.uppercased())
                .font(WordlyTypography.microLabel)
                .tracking(WordlyTypography.microLabelTracking)
                .foregroundStyle(word.atmosphere.tint)

            HeroWordText(word: word.word)

            Text(word.phonetic)
                .font(.subheadline)
                .tracking(WordlyTypography.phoneticTracking)
                .foregroundStyle(WordlyColor.textMuted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(word.word), \(word.partOfSpeech), pronounced \(word.phonetic)")
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: Pre-reveal zone

    private var revealZone: some View {
        VStack(spacing: WordlySpacing.lg) {
            if showsSwipeHint {
                SwipeHintView()
                    .transition(.opacity)
            }

            RevealButton(
                prompt: "Do you know this word?",
                title: "Reveal definition",
                action: onReveal
            )
        }
        .frame(maxWidth: .infinity)
    }
}

/// The hero word.
///
/// Scales with Dynamic Type, drops to a smaller base size for long words, and
/// is allowed to wrap to two lines before it starts to shrink — so
/// "Incomprehensible" stays readable instead of clipping.
private struct HeroWordText: View {
    let word: String

    @ScaledMetric(relativeTo: .largeTitle) private var scaleUnit: CGFloat = 100

    var body: some View {
        Text(word)
            .font(WordlyTypography.display(scaledSize, weight: .light))
            .italic()
            .foregroundStyle(WordlyColor.textPrimary)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.55)
            .allowsTightening(true)
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier(AccessibilityID.heroWord)
    }

    private var scaledSize: CGFloat {
        WordlyTypography.wordDisplaySize(for: word) * (scaleUnit / 100)
    }
}

#Preview("Pre-reveal") {
    ZStack {
        AtmosphereBackground(theme: .warm)
        WordPageView(
            word: .previewSample,
            isActive: true,
            isRevealed: false,
            showsSwipeHint: true,
            status: .unknown,
            isSpeaking: false,
            onReveal: {},
            onAssessment: { _ in },
            onListen: {},
            onNextWord: {}
        )
    }
    .preferredColorScheme(.dark)
}

#Preview("Revealed · long word") {
    ZStack {
        AtmosphereBackground(theme: .cosmic)
        WordPageView(
            word: VocabularyWord.previewSamples[2],
            isActive: true,
            isRevealed: true,
            showsSwipeHint: false,
            status: .stillLearning,
            isSpeaking: true,
            onReveal: {},
            onAssessment: { _ in },
            onListen: {},
            onNextWord: {}
        )
    }
    .preferredColorScheme(.dark)
}
