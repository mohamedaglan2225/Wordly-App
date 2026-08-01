import SwiftUI

/// A per-word visual atmosphere.
///
/// Each theme controls the accent tint (part-of-speech label, progress bar,
/// example rule) and a single lightweight radial glow behind the content.
/// Everything is a gradient or a shape — there is no particle system.
enum AtmosphereTheme: String, Codable, CaseIterable, Sendable {
    /// Warm coral — transient, creative words.
    case warm
    /// Violet — abstract, introspective words.
    case violet
    /// Calm blue-grey — structural, analytical words.
    case graphite
    /// Soft green — natural, growth words.
    case emerald
    /// Deep blue — technical, expansive words.
    case cosmic
    /// Amber — cultural, artistic words.
    case amber

    /// Fallback used when a word declares an unknown atmosphere.
    static let fallback: AtmosphereTheme = .violet

    /// Accent tint. Every value clears 5:1 against ``WordlyColor/background``.
    var tint: Color {
        switch self {
        case .warm: Color(hex: 0xFF9B6A)
        case .violet: Color(hex: 0xA078FF)
        case .graphite: Color(hex: 0x82A0C8)
        case .emerald: Color(hex: 0x3CBE7D)
        case .cosmic: Color(hex: 0x6080F0)
        case .amber: Color(hex: 0xF0BC48)
        }
    }

    /// Where the radial glow is anchored, in unit space.
    var glowAnchor: UnitPoint {
        switch self {
        case .warm: UnitPoint(x: 0.20, y: 0.10)
        case .violet: UnitPoint(x: 0.80, y: 0.14)
        case .graphite: UnitPoint(x: 0.50, y: 0.06)
        case .emerald: UnitPoint(x: 0.26, y: 0.20)
        case .cosmic: UnitPoint(x: 0.70, y: 0.12)
        case .amber: UnitPoint(x: 0.36, y: 0.14)
        }
    }

    /// Peak opacity of the radial glow.
    var glowOpacity: Double {
        switch self {
        case .warm: 0.11
        case .violet: 0.13
        case .graphite: 0.10
        case .emerald: 0.10
        case .cosmic: 0.12
        case .amber: 0.10
        }
    }

    /// Human-readable name, used in accessibility descriptions.
    var displayName: String {
        switch self {
        case .warm: "Warm coral"
        case .violet: "Violet"
        case .graphite: "Calm blue"
        case .emerald: "Soft green"
        case .cosmic: "Deep blue"
        case .amber: "Amber"
        }
    }
}
