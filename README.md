# Wordly

A native iOS vocabulary MVP built in SwiftUI. Wordly shows one word at a time in
a full-screen, vertically swipeable feed, and asks you to recall each meaning
before it shows the answer. Words you mark as still learning come back in a
later session.

- **Platform:** iPhone only — iPad is not supported
- **Orientation:** portrait only
- **Minimum OS:** iOS 17.0+
- **Appearance:** dark-first — the app ships dark-only (see [Known limitations](#known-limitations))
- **UI:** SwiftUI — no UIKit view controllers, no WebView
- **Language:** Swift 5 language mode (builds with the Swift 6.3 compiler)
- **Dependencies:** none — Apple frameworks only
- **Network:** none — the app is fully offline

---

## Screenshots

Captured from the app running on an iPhone 17 simulator.

| Welcome | Level | Interests |
| --- | --- | --- |
| ![Welcome screen](docs/screenshots/01-welcome.png) | ![Vocabulary level step](docs/screenshots/02-level.png) | ![Interests step](docs/screenshots/03-interests.png) |

| Completion | Word feed | Recall panel |
| --- | --- | --- |
| ![Onboarding completion](docs/screenshots/04-completion.png) | ![Word feed before reveal](docs/screenshots/05-feed.png) | ![Definition panel after reveal](docs/screenshots/06-recall-panel.png) |

---

## Run it

```bash
open Wordly.xcodeproj      # then ⌘R on the Wordly scheme
```

Or from the command line, using a generic destination:

```bash
xcodebuild build -project Wordly.xcodeproj -scheme Wordly \
  -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO
```

No configuration, API keys, signing team or network access are required for the
simulator. For a device build, set your own `DEVELOPMENT_TEAM`.

### Run the tests

Tests need a concrete destination. Pick a simulator from your own machine:

```bash
xcrun simctl list devices available | grep iPhone   # copy a UDID

# Unit tests; use -only-testing:WordlyUITests for the UI suite
xcodebuild test -project Wordly.xcodeproj -scheme Wordly \
  -destination "platform=iOS Simulator,id=<YOUR_UDID>" \
  -only-testing:WordlyTests CODE_SIGNING_ALLOWED=NO
```

`name=iPhone 17` also works, but only if exactly one simulator has that name;
with several runtimes installed it is ambiguous. The accessibility suite is
worth a second run on a small iPhone.

---

## Features

### Onboarding — four screens

1. **Welcome** — wordmark, headline, one call to action.
2. **Vocabulary level** — single-select, required.
3. **Interests** — ten optional topic chips; skipping is a low-emphasis action.
4. **Completion** — animated ring and a summary of what the answers will do.

Answers and the current step are written straight through to storage, so
stepping backwards keeps selections and force-quitting mid-flow resumes on the
same screen. Learning Goals was removed because Interests already covers the
category axis directly.

### Personalization

Level and interests reorder the feed. For words not yet assessed:

| Rank | Word matches |
| --- | --- |
| 1 | the chosen level **and** one of the chosen interests |
| 2 | the chosen level |
| 3 | one of the chosen interests |
| 4 | neither |

Ranking reorders but does not filter, so skipping the interests step is safe.
Each interest maps one-to-one onto a vocabulary category.

### Word swiping

- Full-screen vertical paging on `ScrollView` + `scrollTargetBehavior(.paging)`
  + `scrollPosition(id:)`, so momentum, VoiceOver scrolling and Full Keyboard
  Access work without being reimplemented.
- The atmosphere cross-fades between six themes as you page.
- The incoming page settles with a spring; one light haptic per settled page.
- First-use-only swipe hint, retired after the first swipe.
- Header shows the wordmark, a `Today · 4 of 32` label, a progress bar and the
  save toggle. Its height is measured at runtime.
- The last viewed word is restored on relaunch; a stale id falls back to the first.

### Recall Mode

Before reveal the page shows part of speech, the word and its phonetic; the
definition is not in the view tree until revealed. Tapping **Reveal definition**
brings in the definition, the example, then the actions — **I knew it**,
**Still learning**, **Save for review**, **Listen** and **Next word**.

Those answers decide the next session's order:

| Rank | Group |
| --- | --- |
| 1 | `stillLearning` |
| 2 | `savedForLater` |
| 3 | unassessed, ordered by the onboarding answers |
| 4 | `knewIt` |

Within the review groups the least recently seen word comes first (ascending
`updatedAt`). Ranking runs once per feed load, so assessing the current word
does not reshuffle the page in front of you.

### Supporting behaviour

- Save toggle with a bounce, a symbol-replace transition, and asymmetric haptics.
- A single toast that replaces rather than stacks, passes touches through, and
  is announced to VoiceOver.
- A failed write is not reported as a success — see [Error handling](#error-handling).
- On-device pronunciation via `AVSpeechSynthesizer`, with an animated waveform.
- Loading skeleton, empty state and recoverable error state.

### Not built

Out of scope and absent from the codebase: premium/paywall, monetisation,
notifications, alternate app icons, widgets, authentication, any backend, a
categories page, a practice tab, a settings tab, bottom navigation, analytics,
and a saved-words screen.

---

## Architecture

Feature-first MVVM with constructor-based dependency injection and the
Observation framework.

```
WordlyApp
  └── AppDependencies             composition root — built once, passed via .environment
        ├── UserPreferences       UserDefaults-backed, observable
        ├── LearningProgressStoring  SwiftData-backed protocol
        ├── VocabularyRepository  protocol
        ├── HapticsClient         closure-based façade
        └── PronunciationSpeaker  AVSpeechSynthesizer wrapper
  └── RootView                    the app's only routing decision
        ├── OnboardingFlowView → OnboardingViewModel
        └── VocabularyFeedView → VocabularyViewModel → FeedRanker
```

- **No singletons.** `AppDependencies.live()` builds the graph; previews and
  tests build their own with an in-memory container, a scratch defaults suite
  and silent haptics.
- **View models own behaviour, views own layout.** Neither view model imports
  SwiftUI; both are `@Observable` classes, unit-tested directly.
- **Ranking sits outside the view model.** `FeedRanker` is a pure value type
  with no SwiftUI, storage or clock dependencies.
- **Two storage layers, chosen by shape of data.** Flags and small selections go
  to `UserDefaults`; per-word progress is relational and grows, so SwiftData.
- **Storage is behind a protocol** so tests can inject a failing store.

```
Wordly/
  App/              WordlyApp, RootView, AppDependencies
  Core/             DesignSystem (tokens + 15 reusable controls), Haptics,
                    Audio, Storage, Extensions
  Features/         Onboarding, Vocabulary (incl. Services/FeedRanker)
  Resources/        vocabulary.json
  PreviewContent/   StubVocabularyRepository, sample words, preview graph
WordlyTests/        7 unit-test suites
WordlyUITests/      3 UI-test suites + shared helpers
```

---

## Local data

`Wordly/Resources/vocabulary.json` ships in the app bundle and holds **32
words**, each with `id`, `word`, `phonetic`, `partOfSpeech`, `definition`,
`example`, `category`, `level` and `atmosphere`. Definitions and examples are
written for this project. The data layer sits behind an `async throws`
repository protocol, so a network implementation could replace the local one
without touching the presentation layer.

Coverage, asserted by `VocabularyDataTests`:

| Category | Beginner | Intermediate | Advanced | Total |
| --- | --- | --- | --- | --- |
| Business | 1 | 2 | 1 | 4 |
| Technology | 1 | 2 | 1 | 4 |
| Psychology | 1 | 1 | 1 | 3 |
| Creativity | 1 | 1 | 1 | 3 |
| Relationships | 1 | 1 | 1 | 3 |
| Literature | 1 | 1 | 1 | 3 |
| Science | 1 | 1 | 1 | 3 |
| Lifestyle | 1 | 1 | 1 | 3 |
| Philosophy | 1 | 1 | 1 | 3 |
| Economics | 1 | 1 | 1 | 3 |
| **Total** | **10** | **12** | **10** | **32** |

### Error handling

Decoding is strict: a missing or malformed field throws
`VocabularyRepositoryError.decodingFailed` and is logged through OSLog. The one
exception is an unrecognised `atmosphere`, which falls back to the default theme
rather than dropping an otherwise valid word.

`LearningProgressStore` throws on write failure, and `VocabularyViewModel` plays
the success haptic and toast only after the write is confirmed; on failure the
user gets an error haptic, an error toast, and a bookmark that still matches
what is stored. If the on-disk SwiftData store cannot be opened at all, the app
logs it and continues in memory rather than crashing.

---

## Persistence

| State | Store |
| --- | --- |
| Onboarding completed | `UserDefaults` |
| Selected level / interests | `UserDefaults` |
| Current onboarding step | `UserDefaults` |
| Last viewed word | `UserDefaults` |
| Swipe tutorial completed | `UserDefaults` |
| Saved words + learning status + last-updated | SwiftData `WordProgress` |

The onboarding step is stored as a string raw value, not an index, so adding or
removing a step cannot repoint an old value at a different screen; anything
unrecognised falls back to Welcome. The retired `onboarding.goals` key is
cleared on reset.

Duplicate progress records are prevented two ways: `wordID` is
`@Attribute(.unique)`, and the store fetches an existing record before
inserting. `UserPreferences` observes each preference separately, so the
per-swipe last-viewed-word write does not invalidate readers of unrelated keys.
Both behaviours are covered by tests.

---

## Accessibility

- **Dynamic Type everywhere**, including the serif display face —
  `Font.system(design: .serif)` does not scale on its own, so display sizes use
  `@ScaledMetric`.
- **The feed header's height is measured, not assumed**, so it cannot overlap
  the word at large text sizes. Asserted by a UI test at AccessibilityXXXL.
- **Everything scrolls**, including the onboarding footer at accessibility sizes
  and the reveal panel internally.
- **Nothing truncates.** Buttons and labels wrap rather than clip.
- **Selection is never colour-only** — indicators change shape and gain a glyph,
  chips gain a checkmark, assessments carry distinct SF Symbols, and the active
  step dot changes width.
- **Touch targets** are at least 44×44 pt.
- **VoiceOver**: labels and hints on every control, `.isSelected` traits on
  toggles and assessments, combined elements for the word block and example,
  header traits on titles, and a group value for the level radio set.
- **Toasts are announced** via `AccessibilityNotification.Announcement`, since
  the toast cannot be focused — including when a save fails.
- **A "Next word" accessibility action** on every page, so advancing before
  revealing does not require a scroll gesture.
- **Contrast is measured.** `DesignSystemTests` computes WCAG 2.1 relative
  luminance and requires ≥4.5:1 for every text colour, the disabled and
  primary-button labels, and all six atmosphere tints.
- **Reduce Motion** removes translations, springs, scaling, staggers and
  sparkles; unit tests assert every token collapses and every delay goes to zero.
- **Reduce Transparency** flattens the atmosphere glow.

---

## Haptics and animations

Motion tokens live in `WordlyMotion`, and every animated view resolves them
through `WordlyMotion.resolve(_:reduceMotion:)`.

| Moment | Motion | Haptic |
| --- | --- | --- |
| Card / chip selection | 0.18 s colour + border, 0.97 press scale | soft impact |
| Screen transition | 0.30 s directional slide + fade | light impact @ 0.55 |
| Completion | ring sweep → checkmark pop → sparkles, ~0.85 s | success notification |
| Reveal | panel rises; definition → example → actions | soft impact @ 0.7 |
| Page settled | spring scale/opacity on the incoming page | light impact, once per page |
| Save / remove | 1.22 bounce + symbol replace | success notification / light @ 0.6 |
| Failed write | error toast | error notification |
| Speaking | three-bar waveform pulse | — |

`HapticsClient` is a struct of closures with `.live` and `.noop`
implementations, owned by the view models so a control and its action cannot
both fire. The feed warms the Taptic Engine for the reveal as a page settles.
Simulator tests cannot verify how any of this feels; that needs a device.

---

## Tests

**110 unit tests** across 7 suites:

| Suite | Covers |
| --- | --- |
| `FeedRankerTests` | ordering policy: personalization bands, review resurfacing, recency, stability, no filtering |
| `VocabularyViewModelTests` | load states, paging, index safety, ordering at load and its stability within a session, reveal, saves, assessments, write failures |
| `OnboardingTests` | selection rules, navigation, answer and step persistence, fallback, reset, observation scope |
| `VocabularyDataTests` | decoding, field completeness, level and interest coverage, non-empty feed, repository failures |
| `LearningProgressStoreTests` | bookmarks, status, review snapshots, recency, duplicate prevention, reset |
| `PronunciationSpeakerTests` | speech state machine and audio-session lifecycle |
| `DesignSystemTests` | WCAG contrast, responsive hero sizing, Reduce Motion resolution |

**29 UI tests** across 3 suites: onboarding (including resuming mid-flow after a
force-quit), the vocabulary feed (reveal, save, toast placement, persistence
across termination, swipe paging, error and empty states), and an accessibility
suite at `AccessibilityXXXL`.

Passing tests are not a claim that the app is bug-free — see below.

---

## Known limitations

- **Dark-only.** `UIUserInterfaceStyle` is `Dark` and colours are fixed hex
  tokens, not adaptive asset colours. A Light Mode user cannot opt out.
- **iPhone portrait only.** Landscape was never designed for, so it is not
  advertised rather than shipped untested.
- **Not every visual constant is a token.** The design system covers everything
  that repeats, but some one-off values (illustration sizes, glow offsets,
  sparkle positions) are local literals.
- **The daily set is the whole dataset.** All 32 words are shown; there is no
  per-day scheduling or true spaced repetition, just review-first ordering.
- **Saved words are not browsable.** Saving feeds the review order, not a list.
- **Pronunciation is the system voice**, which reads spelling rather than IPA,
  so some words are approximations.
- **No localisation.** Strings are inline English.
- **Audio-session release is verified in code, not by ear.** Tests assert the
  session is not held after speech stops; confirming other apps' audio resumes
  needs a device with music playing.

### Still requires manual verification

- How the haptics feel and whether their weighting reads as intentional.
- Reduce Motion with the system setting enabled.
- VoiceOver's spoken output end to end.
- Background audio resuming after Listen (needs a device playing music).
- Sustained rapid swiping on a physical device.
- The app icon on a real Home Screen.

---

## Design attribution

Design source of truth — Figma Make file:
<https://www.figma.com/make/X9v4oJ0FGuFH7tD6B1E1ot/Implement-User-Request>

The design system was read from that file — colour tokens, type scale, spacing,
radii, atmosphere tints, motion timings and the haptic table — and rebuilt as
native SwiftUI. No generated web code was shipped, and no external fonts or
image assets were downloaded.

**Typography.** The app uses the system faces, **New York** for editorial
display type and **SF Pro** for UI and body copy, chosen to avoid an external
font dependency and to bring Dynamic Type support with them.

Every visual — wordmark, completion ring, sparkles, waveform, atmosphere
gradients — is a native SwiftUI shape. The app icon is an original mark using
the same "W in a ring" monogram the welcome screen draws.

---

## Task 2 — product critique

Observations about the original Vocabulary app.

- **Current UX issue.** The onboarding delays access to the core word-swiping
  experience with non-essential setup and monetization-related steps. Deferring
  these steps would reduce friction and improve time-to-value.
- **Missing feature.** The main feed would benefit from inline active recall,
  allowing users to reveal the definition, mark a word as known or needing
  review, and automatically resurface difficult words in future sessions.
