import Foundation

/// Why the user wants to build their vocabulary. Multi-select.
enum LearningGoal: String, CaseIterable, Identifiable, Codable, Sendable {
    case dailyConversations = "daily"
    case career = "career"
    case readingWriting = "reading"
    case personalDevelopment = "personal"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dailyConversations: "Daily conversations"
        case .career: "Career & professional growth"
        case .readingWriting: "Reading and writing"
        case .personalDevelopment: "Personal development"
        }
    }

    var detail: String {
        switch self {
        case .dailyConversations: "Speak naturally in everyday life"
        case .career: "Communicate confidently at work"
        case .readingWriting: "Strengthen your written expression"
        case .personalDevelopment: "Grow your thinking and awareness"
        }
    }

    /// Atmosphere used to tint the goal screen while this goal is selected.
    var atmosphere: AtmosphereTheme {
        switch self {
        case .dailyConversations: .warm
        case .career: .graphite
        case .readingWriting: .amber
        case .personalDevelopment: .emerald
        }
    }
}

/// Self-reported vocabulary level. Single-select.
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
}
