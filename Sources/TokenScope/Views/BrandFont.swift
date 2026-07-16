import SwiftUI
import CoreText

/// Inter, the brand typeface, registered from the app bundle at launch.
///
/// The kit ships Inter as a variable woff2; macOS cannot load woff2, so the
/// shipped file is that same font converted to TTF (wght axis 100–900 intact,
/// and crucially `tnum` intact — this app is mostly numbers and they must not
/// dance as they tick).
///
/// The subset is Latin only. CJK falls back to the system font, which is correct:
/// the kit has no opinion about Chinese, and PingFang is what a Mac user expects
/// to read. Inter carries the numbers and the Latin, which is what the brand
/// actually specifies.
enum BrandFont {
    /// Registers Inter with Core Text. Idempotent; safe to call more than once.
    static func register() {
        guard let url = Bundle.module.url(forResource: "Inter-variable", withExtension: "ttf") else {
            assertionFailure("Inter-variable.ttf missing from the bundle")
            return
        }
        var error: Unmanaged<CFError>?
        // .process may already have registered it; a duplicate is not a failure.
        if !CTFontManagerRegisterFontsForURL(url as CFURL, .process, &error),
           let err = error?.takeRetainedValue(),
           CFErrorGetCode(err) != Int(CTFontManagerError.alreadyRegistered.rawValue) {
            print("BrandFont: registration failed — \(err)")
        }
    }

    /// True once Inter is actually resolvable. Everything falls back to the
    /// system font if this is false, rather than rendering in Times.
    static var isAvailable: Bool {
        NSFont(name: "Inter", size: 12) != nil
    }
}

extension Font {
    /// Brand UI type. Falls back to the system font if Inter did not register,
    /// so a packaging mistake degrades quietly instead of shipping Times New Roman.
    static func brandUI(size: CGFloat, weight: Font.Weight = .regular) -> Font {
        BrandFont.isAvailable
            ? .custom("Inter", fixedSize: size).weight(weight)
            : .system(size: size, weight: weight)
    }
}
