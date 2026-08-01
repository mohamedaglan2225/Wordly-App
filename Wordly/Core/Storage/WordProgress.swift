import Foundation
import SwiftData

/// How well the user knows a word.
enum LearningStatus: String, Codable, CaseIterable, Sendable {
    /// Never assessed.
    case unknown
    /// The user marked "I knew it".
    case knewIt
    /// The user marked "Still learning".
    case stillLearning
    /// The user marked "Save for later".
    case savedForLater

    var accessibilityDescription: String {
        switch self {
        case .unknown: "Not yet assessed"
        case .knewIt: "Marked as known"
        case .stillLearning: "Marked as still learning"
        case .savedForLater: "Saved for later"
        }
    }
}

/// Per-word learning progress, persisted with SwiftData.
///
/// `wordID` is unique so a word can only ever have one progress record; the
/// store also fetches before inserting, which keeps the invariant explicit
/// rather than relying on upsert behaviour alone.
@Model
final class WordProgress {
    @Attribute(.unique) var wordID: String
    var statusRawValue: String
    var isSaved: Bool
    var updatedAt: Date

    var status: LearningStatus {
        get { LearningStatus(rawValue: statusRawValue) ?? .unknown }
        set { statusRawValue = newValue.rawValue }
    }

    init(
        wordID: String,
        status: LearningStatus = .unknown,
        isSaved: Bool = false,
        updatedAt: Date = .now
    ) {
        self.wordID = wordID
        self.statusRawValue = status.rawValue
        self.isSaved = isSaved
        self.updatedAt = updatedAt
    }
}
