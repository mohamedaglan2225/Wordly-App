import Foundation

/// A single vocabulary entry.
///
/// Decoded from the bundled `vocabulary.json`. The shape is intentionally flat
/// so a future remote API can serve the same payload unchanged.
struct VocabularyWord: Identifiable, Hashable, Codable, Sendable {
    let id: String
    let word: String
    let phonetic: String
    let partOfSpeech: String
    let definition: String
    let example: String
    let category: String
    let level: VocabularyLevel
    let atmosphere: AtmosphereTheme

    enum CodingKeys: String, CodingKey {
        case id, word, phonetic, partOfSpeech, definition, example, category, level, atmosphere
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        word = try container.decode(String.self, forKey: .word)
        phonetic = try container.decode(String.self, forKey: .phonetic)
        partOfSpeech = try container.decode(String.self, forKey: .partOfSpeech)
        definition = try container.decode(String.self, forKey: .definition)
        example = try container.decode(String.self, forKey: .example)
        category = try container.decode(String.self, forKey: .category)
        level = try container.decode(VocabularyLevel.self, forKey: .level)

        // An unrecognised atmosphere is a content problem, not a fatal one:
        // fall back to the default theme rather than dropping the whole word.
        let rawAtmosphere = try container.decode(String.self, forKey: .atmosphere)
        atmosphere = AtmosphereTheme(rawValue: rawAtmosphere) ?? .fallback
    }

    init(
        id: String,
        word: String,
        phonetic: String,
        partOfSpeech: String,
        definition: String,
        example: String,
        category: String,
        level: VocabularyLevel,
        atmosphere: AtmosphereTheme
    ) {
        self.id = id
        self.word = word
        self.phonetic = phonetic
        self.partOfSpeech = partOfSpeech
        self.definition = definition
        self.example = example
        self.category = category
        self.level = level
        self.atmosphere = atmosphere
    }
}

/// Envelope of the bundled dataset, so the file can carry a version alongside
/// the words without changing the word shape.
struct VocabularyFile: Codable, Sendable {
    let version: Int
    let words: [VocabularyWord]
}
