import SwiftUI
import AppKit

struct TokenScopeApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var state = AppState()
    @StateObject private var preferences = AppPreferences()

    var body: some Scene {
        MenuBarExtra {
            RootView()
                .environmentObject(state)
                .environment(\.appLanguage, preferences.language)
                .environment(\.locale, preferences.language.locale)
                .preferredColorScheme(preferences.appearance.colorScheme)
        } label: {
            // The menu bar IS the first screen: today's total always,
            // live burn rate appended while anything is running.
            HStack(spacing: 3) {
                // The brand mark, mono variant. Rasterised, not a live view:
                // MenuBarExtra's label only honours Text and Image, and a live
                // SwiftUI view there draws nothing at all. See BrandMark.menuBarImage.
                Image(nsImage: markImage)
                Text(menuTitle)
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .monospacedDigit()
            }
        }
        .menuBarExtraStyle(.window)

        Settings {
            TokenScopeSettingsView()
                .environmentObject(preferences)
                .environment(\.appLanguage, preferences.language)
                .environment(\.locale, preferences.language.locale)
                .preferredColorScheme(preferences.appearance.colorScheme)
        }
    }

    /// Rendered once: ImageRenderer is not free and the mark never changes.
    private let markImage = BrandMark.menuBarImage()

    private var menuTitle: String {
        let today = state.todayTokens.tokenAbbreviated
        let rate = state.totalBurnRate
        guard rate > 0 else { return today }
        return "\(today) \(Int(rate).tokenAbbreviated)/m"
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        BrandFont.register()
        NSApp.setActivationPolicy(.accessory)
    }
}
