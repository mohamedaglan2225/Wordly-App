import Foundation

/// The single OSLog subsystem for the app, so the identifier is declared once
/// rather than repeated as a string literal at every logger site.
enum WordlyLog {
    static let subsystem = "com.wordly.app"
}
