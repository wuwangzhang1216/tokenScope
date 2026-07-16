import SwiftUI

/// The tokenScope brand palette, verbatim from
/// `tokens/tokenScope-design-tokens.json`. These are fixed brand values: they do
/// NOT re-resolve per appearance the way `Surface.*` does, because a brand colour
/// that shifts with the system theme is no longer the brand colour.
///
/// "Signal Blue is an accent, not a field color in everyday layouts."
enum BrandColor {
    /// Primary type / dark surface.
    static let scopeInk = Color(red: 0x0B / 255, green: 0x12 / 255, blue: 0x20 / 255)
    /// The token. CTA. Active state. One accent, and only one.
    static let signalBlue = Color(red: 0x31 / 255, green: 0x5C / 255, blue: 0xFF / 255)
    /// Secondary type.
    static let slate = Color(red: 0x59 / 255, green: 0x65 / 255, blue: 0x79 / 255)
    /// Borders / dividers.
    static let mist = Color(red: 0xE8 / 255, green: 0xEC / 255, blue: 0xF3 / 255)
    /// Subtle surfaces.
    static let cloud = Color(red: 0xF7 / 255, green: 0xF9 / 255, blue: 0xFC / 255)
}
