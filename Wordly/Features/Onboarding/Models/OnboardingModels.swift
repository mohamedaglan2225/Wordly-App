import Foundation

/// Self-reported vocabulary level. Single-select.
///
/// Drives feed ordering: words at the chosen level are surfaced first. See
/// ``FeedRanker``.
enum VocabularyLevel: String, CaseIterable, Identifiable, Codable, Sendable {
    case beginner
    case intermediate
    case advanced

    var id: String { rawValue }

    var title: String {
        switch self {
        case .beginner: "Beginner"
        case .intermediate: "Intermediate"
        case .advanced: "Advanced"
        }
    }

    var detail: String {
        switch self {
        case .beginner: "Everyday words and foundational vocabulary."
        case .intermediate: "Nuanced language with varied expression."
        case .advanced: "Rare, precise, and sophisticated words."
        }
    }
}

/// A topic the user wants their words drawn from. Multi-select.
///
/// Each case maps one-to-one onto a `VocabularyWord.category` value, which is
/// what lets the interest selection actually reorder the feed instead of being
/// stored and forgotten. `VocabularyDataTests` asserts every case has at least
/// one word at every level, so no selection can leave a topic unrepresented.
enum Interest: String, CaseIterable, Identifiable, Codable, Sendable {
    case business
    case technology
    case psychology
    case creativity
    case relationships
    case literature
    case science
    case lifestyle
    case philosophy
    case economics

    var id: String { rawValue }

    var title: String {
        rawValue.prefix(1).uppercased() + rawValue.dropFirst()
    }

    /// The `VocabularyWord.category` value this interest draws from.
    var category: String { title }

    /// Case-insensitive, so a capitalisation change on the content side cannot
    /// silently switch personalization off.
    func matches(category: String) -> Bool {
        category.compare(rawValue, options: .caseInsensitive) == .orderedSame
    }
}

extension Set<Interest> {
    /// Whether any selected interest covers `category`.
    func covers(category: String) -> Bool {
        contains { $0.matches(category: category) }
    }
}
