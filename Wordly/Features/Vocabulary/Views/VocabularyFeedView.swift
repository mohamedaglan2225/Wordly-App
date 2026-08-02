import SwiftUI

/// The main experience: a vertically paged feed of vocabulary words.
///
/// Uses the native iOS 17 scrolling stack — `scrollTargetBehavior(.paging)`
/// over viewport-sized pages, driven by a `scrollPosition` binding — rather
/// than a hand-rolled drag gesture, so momentum, rubber-banding, accessibility
/// scrolling and Full Keyboard Access all behave as users expect.
struct VocabularyFeedView: View {
    @Environment(AppDependencies.self) private var dependencies
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var viewModel: VocabularyViewModel?

    /// Starting estimate for the space each page reserves for the floating
    /// header, used only until the header reports its real height. Scales with
    /// Dynamic Type so the estimate stays close at every text size.
    @ScaledMetric(relativeTo: .headline) private var estimatedHeaderHeight = WordlySpacing.feedHeaderEstimate

    /// The header's measured height. Preferred over the estimate as soon as it
    /// arrives, so large Dynamic Type sizes can never let the header overlap
    /// the word beneath it.
    @State private var measuredHeaderHeight: CGFloat?

    private var reservedHeaderHeight: CGFloat {
        measuredHeaderHeight ?? estimatedHeaderHeight
    }

    var body: some View {
        ZStack(alignment: .top) {
            AtmosphereBackground(theme: viewModel?.currentTheme ?? .fallback)

            if let viewModel {
                // The header floats above the pages rather than insetting the
                // scroll view: an inset would let the previous page's content
                // scroll visibly underneath it.
                content(viewModel)
                header(viewModel)
                toastOverlay(viewModel)
            }
        }
        .task {
            if viewModel == nil {
                viewModel = VocabularyViewModel(
                    repository: dependencies.repository,
                    progressStore: dependencies.progressStore,
                    preferences: dependencies.preferences,
                    haptics: dependencies.haptics,
                    speaker: dependencies.speaker
                )
            }
            if viewModel?.state == .loading {
                await viewModel?.load()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active {
                viewModel?.stopSpeaking()
            }
        }
    }

    // MARK: States

    @ViewBuilder
    private func content(_ viewModel: VocabularyViewModel) -> some View {
        switch viewModel.state {
        case .loading:
            LoadingSkeleton()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .transition(.opacity)

        case .empty:
            EmptyStateView {
                Task { await viewModel.retry() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)

        case .failed:
            ErrorStateView {
                Task { await viewModel.retry() }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.opacity)

        case .loaded:
            feed(viewModel)
        }
    }

    // MARK: Feed

    private func feed(_ viewModel: VocabularyViewModel) -> some View {
        @Bindable var bindableViewModel = viewModel

        // A page has to be *exactly* the height of the scroll viewport,
        // otherwise every page shows a sliver of its neighbour. Measuring the
        // viewport directly is more reliable here than `containerRelativeFrame`,
        // which resolves against the safe-area-inset container and so can come
        // up short of the full-bleed viewport.
        return GeometryReader { proxy in
            ScrollView(.vertical) {
                LazyVStack(spacing: 0) {
                    ForEach(viewModel.words) { word in
                        page(for: word, viewModel: viewModel)
                            .padding(.top, proxy.safeAreaInsets.top + reservedHeaderHeight)
                            .frame(width: proxy.size.width, height: proxy.size.height)
                            .id(word.id)
                    }
                }
                .scrollTargetLayout()
            }
            .scrollTargetBehavior(.paging)
            .scrollIndicators(.hidden)
            // Scroll views don't clip by default, so without this the page
            // above bleeds into the status-bar strip.
            .clipped()
            .scrollPosition(id: $bindableViewModel.visibleWordID)
            .onChange(of: viewModel.visibleWordID) { _, newValue in
                viewModel.handleVisibleWordChange(to: newValue)
            }
            .accessibilityIdentifier(AccessibilityID.vocabularyFeed)
        }
    }

    private func page(for word: VocabularyWord, viewModel: VocabularyViewModel) -> some View {
        let isActive = viewModel.visibleWordID == word.id
        return WordPageView(
            word: word,
            isActive: isActive,
            isRevealed: viewModel.isRevealed(word.id),
            showsSwipeHint: viewModel.showsSwipeHint && isActive,
            status: viewModel.status(for: word.id),
            isSpeaking: viewModel.isSpeaking(word.id),
            onReveal: { viewModel.reveal(word.id) },
            onAssessment: { status in viewModel.recordAssessment(status, for: word.id) },
            onListen: { viewModel.speak(word) },
            onNextWord: {
                withAnimation(WordlyMotion.resolve(.wordEnter, reduceMotion: reduceMotion)) {
                    viewModel.advanceToNextWord()
                }
            }
        )
    }

    // MARK: Chrome

    private func header(_ viewModel: VocabularyViewModel) -> some View {
        Group {
            if viewModel.state == .loaded {
                WordHeader(
                    progressText: viewModel.progressText,
                    progressFraction: viewModel.progressFraction,
                    tint: viewModel.currentTheme.tint,
                    isSaved: viewModel.isCurrentWordSaved,
                    onToggleSaved: {
                        guard let id = viewModel.currentWord?.id else { return }
                        viewModel.toggleSaved(id)
                    }
                )
                // Each page reserves the header's real height. A fixed reserve
                // overlaps the word at large text sizes.
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(key: HeaderHeightKey.self, value: proxy.size.height)
                    }
                )
            }
        }
        .onPreferenceChange(HeaderHeightKey.self) { height in
            // Nothing downstream feeds back into the header's own height, so
            // this settles in a single pass. The tolerance stops sub-pixel
            // churn from re-laying out the whole feed.
            guard height > 0, abs(height - (measuredHeaderHeight ?? 0)) > 0.5 else { return }
            measuredHeaderHeight = height
        }
    }

    /// The toast sits directly below the header — never over "Do you know this
    /// word?" or the reveal button — and never takes touches.
    ///
    /// Also announced to VoiceOver: the toast cannot be focused, so a save —
    /// or a failed save — would otherwise go unheard.
    private func toastOverlay(_ viewModel: VocabularyViewModel) -> some View {
        Group {
            if let toast = viewModel.toast.toast {
                ToastView(toast: toast)
                    .padding(.top, reservedHeaderHeight + WordlySpacing.xs)
                    .padding(.horizontal, WordlySpacing.screenGutter)
                    .transition(
                        reduceMotion
                            ? .opacity
                            : .opacity.combined(with: .move(edge: .top))
                    )
            }
        }
        .animation(WordlyMotion.resolve(.toast, reduceMotion: reduceMotion), value: viewModel.toast.toast)
        .allowsHitTesting(false)
        .onChange(of: viewModel.toast.toast) { _, newValue in
            guard let newValue else { return }
            AccessibilityNotification.Announcement(newValue.message).post()
        }
    }
}

/// Reports the floating header's rendered height back to the feed.
private struct HeaderHeightKey: PreferenceKey {
    static let defaultValue: CGFloat = 0

    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

#Preview("Loaded") {
    VocabularyFeedView()
        .environment(AppDependencies.preview)
        .preferredColorScheme(.dark)
}

#Preview("Loading") {
    VocabularyFeedView()
        .environment(
            AppDependencies.makePreview(
                repository: StubVocabularyRepository(
                    result: .success(VocabularyWord.previewSamples),
                    delay: .seconds(30)
                )
            )
        )
        .preferredColorScheme(.dark)
}

#Preview("Empty") {
    VocabularyFeedView()
        .environment(
            AppDependencies.makePreview(repository: StubVocabularyRepository(result: .success([])))
        )
        .preferredColorScheme(.dark)
}

#Preview("Error") {
    VocabularyFeedView()
        .environment(
            AppDependencies.makePreview(
                repository: StubVocabularyRepository(result: .failure(VocabularyRepositoryError.simulated))
            )
        )
        .preferredColorScheme(.dark)
}
