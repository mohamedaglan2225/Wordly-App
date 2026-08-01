import SwiftUI

/// The revealed state: definition, example, self-assessment and the audio /
/// next-word footer.
///
/// Content enters in three beats — definition, then example, then the actions —
/// using opacity plus a small rise. Everything scrolls when it cannot fit, so
/// long definitions and large accessibility text sizes stay reachable.
struct DefinitionPanel: View {
    let word: VocabularyWord
    let status: LearningStatus
    let isSpeaking: Bool
    let onAssessment: (LearningStatus) -> Void
    let onListen: () -> Void
    let onNextWord: () -> Void
    /// Ceiling for the panel, so the word above it never disappears entirely.
    let maxHeight: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hasEntered = false
    @State private var contentHeight: CGFloat = 0

    private var tint: Color { word.atmosphere.tint }

    /// Height of the grabber and the padding above the content.
    private static let chromeHeight: CGFloat = 4 + WordlySpacing.sm + WordlySpacing.md

    /// The panel is as tall as its content, up to `maxHeight`.
    ///
    /// A `ScrollView` accepts any height it is offered, so it cannot ask a
    /// stack for the room it needs. Measuring the content and setting the
    /// height explicitly is what stops a flexible sibling — the word zone —
    /// from squeezing the footer off a small screen.
    private var resolvedHeight: CGFloat? {
        guard contentHeight > 0 else { return nil }
        return min(contentHeight + Self.chromeHeight, maxHeight)
    }

    var body: some View {
        VStack(spacing: 0) {
            grabber

            ScrollView {
                VStack(alignment: .leading, spacing: WordlySpacing.md) {
                    definition
                        .stagedEntrance(hasEntered, delay: WordlyMotion.RevealDelay.definition, reduceMotion: reduceMotion)

                    example
                        .stagedEntrance(hasEntered, delay: WordlyMotion.RevealDelay.example, reduceMotion: reduceMotion)

                    Rectangle()
                        .fill(WordlyColor.borderSubtle)
                        .frame(height: 1)
                        .stagedEntrance(hasEntered, delay: WordlyMotion.RevealDelay.divider, reduceMotion: reduceMotion)

                    assessmentRow
                        .stagedEntrance(hasEntered, delay: WordlyMotion.RevealDelay.assessment, reduceMotion: reduceMotion)

                    footer
                        .stagedEntrance(hasEntered, delay: WordlyMotion.RevealDelay.footer, reduceMotion: reduceMotion)
                }
                .padding(.horizontal, WordlySpacing.lg)
                .padding(.bottom, WordlySpacing.lg)
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: PanelContentHeightKey.self,
                            value: proxy.size.height
                        )
                    }
                )
            }
            .scrollIndicators(.hidden)
            .scrollBounceBehavior(.basedOnSize)
            // The panel's surface runs to the bottom edge; its contents stop
            // above the home indicator.
            .safeAreaPadding(.bottom)
        }
        .frame(height: resolvedHeight)
        .onPreferenceChange(PanelContentHeightKey.self) { height in
            contentHeight = height
        }
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: WordlyRadius.xxl,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: 0,
                topTrailingRadius: WordlyRadius.xxl,
                style: .continuous
            )
            .fill(WordlyColor.surface)
            .wordlyShadow(WordlyShadow.panel)
        )
        .onAppear { hasEntered = true }
        .accessibilityIdentifier(AccessibilityID.definitionPanel)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Definition of \(word.word)")
    }

    private var grabber: some View {
        Capsule()
            .fill(WordlyColor.border)
            .frame(width: 34, height: 4)
            .padding(.top, WordlySpacing.sm)
            .padding(.bottom, WordlySpacing.md)
            .accessibilityHidden(true)
    }

    private var definition: some View {
        Text(word.definition)
            .font(.title3)
            .foregroundStyle(WordlyColor.textPrimary)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityLabel("Definition. \(word.definition)")
            .accessibilityIdentifier(AccessibilityID.definitionText)
    }

    private var example: some View {
        HStack(alignment: .top, spacing: WordlySpacing.sm) {
            Rectangle()
                .fill(tint)
                .frame(width: 2)
                .accessibilityHidden(true)

            Text("“\(word.example)”")
                .font(.subheadline)
                .italic()
                .foregroundStyle(WordlyColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, WordlySpacing.sm)
        .padding(.trailing, WordlySpacing.sm)
        .background(
            UnevenRoundedRectangle(
                topLeadingRadius: 0,
                bottomLeadingRadius: 0,
                bottomTrailingRadius: WordlyRadius.md,
                topTrailingRadius: WordlyRadius.md,
                style: .continuous
            )
            .fill(WordlyColor.surfaceRaised)
        )
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Example. \(word.example)")
    }

    private var assessmentRow: some View {
        // Three across normally; stacked once the labels stop fitting at
        // larger text sizes.
        ViewThatFits(in: .horizontal) {
            HStack(spacing: WordlySpacing.xs) { assessmentButtons }
            VStack(spacing: WordlySpacing.xs) { assessmentButtons }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel("How well did you know this word?")
        .accessibilityValue(status.accessibilityDescription)
    }

    @ViewBuilder
    private var assessmentButtons: some View {
        AssessmentButton(
            title: "I knew it",
            systemImage: "checkmark.circle",
            tint: WordlyColor.success,
            isActive: status == .knewIt
        ) {
            onAssessment(.knewIt)
        }
        .accessibilityIdentifier(AccessibilityID.knewItButton)

        AssessmentButton(
            title: "Still learning",
            systemImage: "arrow.triangle.2.circlepath",
            tint: WordlyColor.warning,
            isActive: status == .stillLearning
        ) {
            onAssessment(.stillLearning)
        }
        .accessibilityIdentifier(AccessibilityID.stillLearningButton)

        AssessmentButton(
            title: "Save for later",
            systemImage: "bookmark",
            tint: WordlyColor.accent,
            isActive: status == .savedForLater
        ) {
            onAssessment(.savedForLater)
        }
        .accessibilityIdentifier(AccessibilityID.saveForLaterButton)
    }

    private var footer: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: WordlySpacing.sm) {
                AudioButton(isSpeaking: isSpeaking, tint: tint, action: onListen)
                Spacer(minLength: WordlySpacing.xs)
                nextWordButton
            }

            // At large text sizes the two pills stop fitting side by side.
            VStack(spacing: WordlySpacing.xs) {
                AudioButton(isSpeaking: isSpeaking, tint: tint, action: onListen)
                nextWordButton
            }
        }
    }

    private var nextWordButton: some View {
        TertiaryPillButton(title: "Next word", systemImage: "arrow.right", tint: tint, action: onNextWord)
            .accessibilityLabel("Next word")
            .accessibilityHint("Moves to the next word in today's set")
            .accessibilityIdentifier(AccessibilityID.nextWordButton)
    }
}

/// Reports the natural height of the panel's content to the panel itself.
private struct PanelContentHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

private extension View {
    /// Fade-and-rise entrance at a given beat in the reveal sequence.
    func stagedEntrance(_ isVisible: Bool, delay: Double, reduceMotion: Bool) -> some View {
        opacity(isVisible ? 1 : 0)
            .motionOffset(y: isVisible ? 0 : 10, reduceMotion: reduceMotion)
            .animation(
                WordlyMotion.resolve(.revealStagger, reduceMotion: reduceMotion)
                    .delay(WordlyMotion.resolve(delay: delay, reduceMotion: reduceMotion)),
                value: isVisible
            )
    }
}

#Preview {
    ZStack(alignment: .bottom) {
        AtmosphereBackground(theme: .warm)
        DefinitionPanel(
            word: .previewSample,
            status: .unknown,
            isSpeaking: false,
            onAssessment: { _ in },
            onListen: {},
            onNextWord: {},
            maxHeight: 520
        )
    }
    .preferredColorScheme(.dark)
}
