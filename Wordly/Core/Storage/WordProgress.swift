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
    /// The user marked "Save for review".
    case savedForLater

    var accessibilityDescription: String {
        switch self {
        case .unknown: "Not yet assessed"
        case .knewIt: "Marked as known"
        case .stillLearning: "Marked as still learning"
        case .savedForLater: "Saved for review"
        }
    }
}

/// Value-type view of a persisted ``WordProgress``, so SwiftUI never holds a
/// SwiftData model object.
struct ProgressSnapshot: Equatable, Sendable {
    var status: LearningStatus
    var isSaved: Bool
    /// When the record was last written. ``FeedRanker`` uses it to put the
    /// least recently seen review word first.
    var updatedAt: Date

    static let empty = ProgressSnapshot(status: .unknown, isSaved: false, updatedAt: .distantPast)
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
