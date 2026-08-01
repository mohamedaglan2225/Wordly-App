# Wordly

A native iOS vocabulary-learning MVP built in SwiftUI. Wordly gives you a small
daily set of words in a full-screen, vertically swipeable feed, and asks you to
recall each meaning before it shows you the answer.

- **Platform:** iOS 17.0+
- **UI:** SwiftUI (no UIKit view controllers, no WebView)
- **Language:** Swift 5
- **Dependencies:** none — Apple frameworks only
- **Network:** none — the app is fully offline

---

## Screenshots

| Welcome | Learning goals | Completion |
| --- | --- | --- |
| _add `docs/screenshots/welcome.png`_ | _add `docs/screenshots/goals.png`_ | _add `docs/screenshots/completion.png`_ |

| Word feed | Tap to Reveal | Long word |
| --- | --- | --- |
| _add `docs/screenshots/feed.png`_ | _add `docs/screenshots/revealed.png`_ | _add `docs/screenshots/long-word.png`_ |

---

## Implemented features

**Onboarding**
- Welcome screen with the Wordly wordmark, headline and a single call to action, with a staggered entrance animation.
- Learning goals — multi-select, at least one required. Whole card is tappable; selection is shown by a filled indicator, a checkmark glyph *and* a border change.
- Vocabulary level — single-select with radio semantics and a VoiceOver-readable group value.
- Interests — 10 optional topic chips. With a selection, a primary `Continue · N selected`; with none, a low-emphasis `Continue without interests` text action.
- Completion — animated success ring, pop-in checkmark, four one-shot sparkles, and a summary of the chosen level and topic count. The whole sequence lands in ~0.85 s.
- Selections are written straight through to storage, so stepping backwards never loses them, and onboarding is never shown twice.

**Vocabulary experience**
- Full-screen vertical paging over a daily set, built on `ScrollView` + `scrollTargetBehavior(.paging)` + `scrollPosition(id:)`.
- The atmosphere behind the words cross-fades between themes as you page.
- The active page settles with a restrained spring; a light haptic fires once per settled page, never during the drag.
- First-use-only "Swipe up for the next word" hint, retired permanently after the first completed swipe.
- Header shows the brand, an explicit `Today · 2 of 9` progress label, a themed progress bar, and the bookmark toggle.
- Last viewed word is restored on relaunch; a stale id falls back to the first word.

**Tap to Reveal**
- Before: part of speech, hero word, phonetic, "Do you know this word?" and a reveal button.
- After: an integrated bottom panel with the definition first, the example a beat later, then the actions — fade plus a small rise, ~250–400 ms in total, with a gentle haptic on reveal.
- Revealed state offers *I knew it*, *Still learning*, *Save for later*, *Listen* and *Next word*.
- The panel sizes itself to its content up to a cap and scrolls beyond it, so long definitions, small screens, landscape and accessibility text sizes all stay reachable.

**Supporting behaviour**
- Bookmarking with a bounce, an icon fill transition, a success haptic on save and lighter feedback on removal.
- A single "Saved to your collection" toast that replaces rather than stacks, sits below the header (never over the reveal affordances), passes touches through, and clears itself after ~1.8 s.
- On-device pronunciation via `AVSpeechSynthesizer`, with an animated waveform while speaking.
- Loading skeleton, empty state and recoverable error state.

**Not built** (explicitly out of scope for this test): premium/paywall, monetisation, notifications, alternate icons, widgets, authentication, any backend, categories page, practice tab, settings tab, bottom navigation, analytics.

---

## Technical decisions

**The MVP uses a local JSON dataset to provide a reliable offline-first experience. The data layer is abstracted behind a repository protocol so a remote API can be integrated later without affecting the presentation layer.**

Everything else follows from a few more choices:

- **`async throws` from day one.** `VocabularyRepository.loadWords()` is asynchronous and throwing even though `LocalVocabularyRepository` reads a bundled file. The call sites — and therefore the loading, empty and error states — are already shaped for a network implementation.
- **Two storage layers, chosen by shape of data.** Onboarding flags and selections are small scalars, so they live in `UserDefaults` behind an observable `UserPreferences`. Per-word learning progress is relational and grows, so it lives in SwiftData.
- **One observable preferences object instead of scattered `@AppStorage`.** `@AppStorage` is convenient but binds each screen directly to `UserDefaults.standard`, which makes the state untestable and easy to duplicate. `UserPreferences` wraps an *injected* `UserDefaults`, so unit tests use a scratch suite and UI tests can reset it from a launch argument.
- **No 3D flip on reveal.** The design brief calls for an integrated surface, and a bottom panel is what iOS users already understand. It also keeps the word visible while the definition is read.
- **Native paging over a custom drag gesture.** Using the system scroll stack means momentum, rubber-banding, VoiceOver scrolling and Full Keyboard Access all work without being reimplemented.
- **New York and SF Pro instead of Fraunces and Outfit.** The Figma file specifies two web fonts that cannot be legally bundled here. New York carries the editorial serif voice (wordmark, headings, hero word) and SF Pro carries all UI and body text, which also gives Dynamic Type for free.
- **A slightly darker accent for filled surfaces.** The brand accent `#7C6FFF` renders white text at 3.8:1. Filled controls use `#6B5CF6` (4.7:1) while the brand accent is kept for tints, borders and glows, so the identity is unchanged and button labels clear WCAG AA. This is asserted by a test.

---

## Architecture

MVVM with lightweight, constructor-based dependency injection and the Observation framework.

```
WordlyApp
  └── AppDependencies            composition root — built once, passed via .environment
        ├── UserPreferences      UserDefaults-backed, observable
        ├── LearningProgressStore SwiftData-backed, observable
        ├── VocabularyRepository  protocol
        ├── HapticsClient         closure-based façade
        └── PronunciationSpeaker  AVSpeechSynthesizer wrapper
  └── RootView                   the app's only routing decision
        ├── OnboardingFlowView → OnboardingViewModel
        └── VocabularyFeedView → VocabularyViewModel
```

- **No singletons.** `AppDependencies.live()` builds the graph; everything else receives what it needs. Previews and tests build their own graph with an in-memory SwiftData container, a scratch defaults suite and silent haptics.
- **View models own behaviour, views own layout.** Neither view model imports SwiftUI; both are plain `@Observable` classes and are unit-tested directly.
- **No vocabulary content in views.** Words are decoded from `vocabulary.json` through the repository.
- **The design system is a real layer.** Colour, typography, spacing, radius, shadow, motion and atmosphere tokens live in `Core/DesignSystem` and are the only source of visual constants.

### Project structure

```
Wordly/
  App/                 WordlyApp, RootView, AppDependencies
  Core/
    DesignSystem/      WordlyColor, WordlyTypography, WordlyLayout, WordlyMotion,
                       AtmosphereTheme, AtmosphereBackground, AccessibilityID
      Components/      PrimaryButton, SecondaryButton, SelectionCard, InterestChip,
                       ProgressIndicator, BookmarkButton, ToastView, RevealButton,
                       AssessmentButton, AudioButton, LoadingSkeleton,
                       StatusStateViews (empty + error), BackButton, WordlyPressStyle
    Haptics/           HapticsClient
    Audio/             PronunciationSpeaker
    Storage/           UserPreferences, WordProgress, LearningProgressStore
    Extensions/        Color+Hex, CenteredScrollView
  Features/
    Onboarding/        Models, ViewModels, Views, Components
    Vocabulary/        Models, ViewModels, Views, Components, Repositories
  Resources/           vocabulary.json
  PreviewContent/      StubVocabularyRepository, sample words, preview graph
WordlyTests/           6 unit-test suites
WordlyUITests/         2 UI-test suites + shared helpers
```

---

## Local data strategy

`Wordly/Resources/vocabulary.json` ships in the app bundle and holds nine words,
including the six from the Figma design (Ephemeral, Sonder, Liminal, Laconic,
Pellucid, Soliloquy) plus three deliberately long ones — Counterintuitive,
Meticulousness and Incomprehensible — that exercise the responsive hero
typography.

Each entry carries `id`, `word`, `phonetic`, `partOfSpeech`, `definition`,
`example`, `category`, `level` and `atmosphere`.

Decoding is strict: a missing or malformed field throws
`VocabularyRepositoryError.decodingFailed` and is logged through `OSLog` — never
silently ignored. The one deliberate exception is an unrecognised `atmosphere`
value, which falls back to the default theme rather than dropping an otherwise
valid word; that behaviour is covered by a test.

`StubVocabularyRepository` (in `PreviewContent`) lets previews, unit tests and
UI tests script success, empty and failure results, with an optional delay to
hold the loading skeleton on screen.

---

## Persistence strategy

| State | Store | Why |
| --- | --- | --- |
| Onboarding completed | `UserDefaults` via `UserPreferences` | single boolean flag |
| Selected goals / level / interests | `UserDefaults` via `UserPreferences` | small enum sets |
| Last viewed word | `UserDefaults` via `UserPreferences` | one identifier |
| Swipe tutorial completed | `UserDefaults` via `UserPreferences` | single boolean flag |
| Bookmarked words | SwiftData `WordProgress` | per-word, grows over time |
| Learning status (`unknown` / `knewIt` / `stillLearning` / `savedForLater`) | SwiftData `WordProgress` | per-word, grows over time |

Duplicate progress records are prevented two ways: `wordID` is declared
`@Attribute(.unique)`, and `LearningProgressStore` fetches an existing record
before inserting. A test hammers the store with repeated writes and asserts
exactly one record survives.

If the on-disk SwiftData store cannot be opened, the app logs the failure and
continues with an in-memory store rather than crashing.

---

## Accessibility

- **Dynamic Type everywhere**, including the serif display face — `Font.system(design: .serif)` does not scale on its own, so display sizes are driven by `@ScaledMetric`. The feed header's reserved height scales with it.
- **Everything scrolls.** Onboarding headings scroll with their options, the hero layouts centre while they fit and scroll when they don't, and the reveal panel scrolls internally. Nothing becomes unreachable at accessibility text sizes.
- **Nothing truncates.** Buttons wrap to multiple lines rather than clipping; the daily-progress label wraps; the decorative wordmark is capped so it can't crowd out the label beside it.
- **Selection is never colour-only** — indicators change shape and gain a glyph, chips gain a leading checkmark, and the active step dot changes width.
- **Touch targets** are at least 44×44 pt.
- **VoiceOver**: meaningful labels and hints on every control, `.isSelected` traits on toggles and assessments, combined elements for the word block and the example, a header trait on screen titles, a group value for the level radio set and the assessment row, and a `role: status` toast.
- **Contrast raised over the Figma values** for supporting text: `textSecondary` went from `#9896B4` to `#B4B2CC` (9.4:1) and `textMuted` from `#5C5A74` to `#8B88A6` (5.7:1) — both were below AA on the near-black background. `DesignSystemTests` asserts every text colour, the disabled label, the primary-button label and all six atmosphere tints clear 4.5:1.
- **Reduce Motion** removes translations, springs, scaling and the sparkles, leaving short opacity transitions; all functionality is preserved.
- **Reduce Transparency** flattens the atmosphere glow so text sits on a more uniform field.

---

## Animation and haptics

Motion tokens live in `WordlyMotion` and every animated view resolves them
through `WordlyMotion.resolve(_:reduceMotion:)`, which swaps in a short
`easeOut` when Reduce Motion is on. One switch, applied consistently.

| Moment | Motion | Haptic |
| --- | --- | --- |
| Card / chip selection | 0.18 s colour + border, immediate 0.97 press scale | soft impact |
| Screen transition | ~0.35 s directional slide + fade | — |
| Completion | ring sweep → checkmark pop → sparkles, ~0.85 s total | success notification |
| Reveal | panel rises; definition → example → actions, ~250–400 ms | soft impact at 0.7 intensity |
| Page settled | spring scale/opacity on the incoming page | light impact, once per page |
| Bookmark save / remove | 1.22 bounce + symbol replace | success notification / light impact |
| Speaking | three-bar waveform pulse | — |

Haptics go through `HapticsClient`, a small struct of closures with `.live` and
`.noop` implementations. That keeps the vocabulary of feedback deliberately
closed, lets UI tests silence it via a launch argument, and lets the feed warm
the Taptic Engine for the reveal as soon as a page settles.

---

## Build and run

```bash
# open in Xcode
open Wordly.xcodeproj

# or build from the command line
xcodebuild build \
  -project Wordly.xcodeproj \
  -scheme Wordly \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5' \
  CODE_SIGNING_ALLOWED=NO
```

Then run the `Wordly` scheme on any iOS 17+ simulator or device. No
configuration, API keys or network access are required.

## Run the tests

```bash
# unit tests + UI tests
xcodebuild test \
  -project Wordly.xcodeproj \
  -scheme Wordly \
  -destination 'platform=iOS Simulator,name=iPhone 17,OS=26.5' \
  CODE_SIGNING_ALLOWED=NO

# unit tests only
xcodebuild test ... -only-testing:WordlyTests

# UI tests only
xcodebuild test ... -only-testing:WordlyUITests
```

**54 unit tests** cover JSON decoding, repository success and both failure
modes, the atmosphere fallback, onboarding selection and navigation rules,
selection persistence across relaunch, feed load states, page progression and
index safety, last-viewed-word restoration, swipe-tutorial retirement, reveal
state, bookmark and assessment writes, duplicate-record prevention, the
pronunciation state machine, and WCAG contrast ratios.

**18 UI tests** cover launching into onboarding on a fresh install, the
disabled-until-selected rules, the secondary interests action, selections
surviving back navigation, completing onboarding, onboarding not reappearing
after relaunch, revealing a definition, saving a word, the toast not covering or
blocking the reveal affordances, bookmark persistence across termination,
assessment selection, `Next word`, vertical swipe paging plus hint retirement,
last-viewed-word restoration, rapid pronunciation taps, and the empty and error
states.

UI tests drive the app through the identifiers in `AccessibilityID` and reset
state through the launch arguments in `LaunchArgument`, so copy changes don't
break them.

---

## Known limitations

- **The daily set is the whole dataset.** All nine bundled words are shown; there is no scheduling, spaced repetition or per-day rotation. The chosen level and interests are captured and summarised but do not yet filter the set — that needs a larger corpus than an offline MVP should bundle.
- **Bookmarks are stored but not browsable.** A saved-words collection screen would be the natural next feature; it was outside the stated scope.
- **Landscape is supported, not optimised.** The layout adapts and everything stays reachable, but the design is portrait-first and landscape simply compresses the word zone and scrolls the panel.
- **Pronunciation quality is the system voice.** `AVSpeechSynthesizer` reads the spelling, not the IPA, so a few words are approximations. A bundled audio corpus or an IPA-aware engine would fix this.
- **No localisation.** Strings are inline English. They would move to a string catalogue before shipping.
- **iPad runs the iPhone layout.** The app builds and runs universal, but no iPad-specific layout work was done.

---

## Figma design attribution

Design source of truth — Figma Make file:
<https://www.figma.com/make/X9v4oJ0FGuFH7tD6B1E1ot/Implement-User-Request>

The design system was read from that file (colour tokens, type scale, spacing,
radii, atmosphere tints, motion timings and the haptic table) and rebuilt as
native SwiftUI. No generated web code was shipped, and no external fonts or
image assets were downloaded — the wordmark, completion ring, sparkles,
waveform and atmosphere gradients are all native SwiftUI shapes.

---

## Task 2 — Product critique

- **A current UX problem.** The original product's onboarding can delay users from experiencing the core word-swiping value. A shorter onboarding that defers optional customization reduces friction and gets users to meaningful content faster.
- **A missing feature.** A Tap to Reveal learning mode encourages users to recall a meaning before viewing it, turning passive browsing into active learning and improving engagement.
