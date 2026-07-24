import Foundation
import SwiftUI

enum AppLanguage: String, CaseIterable, Identifiable {
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    static let storageKey = "ts.app.language"
    static let defaultLanguage: AppLanguage = .english

    var id: String { rawValue }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    /// Language names stay in their own language so they remain recognizable
    /// even if the current UI language was selected accidentally.
    var autonym: String {
        switch self {
        case .english: return "English"
        case .simplifiedChinese: return "简体中文"
        }
    }

    static var environmentOverride: AppLanguage? {
        ProcessInfo.processInfo.environment["TS_LANGUAGE"]
            .flatMap(AppLanguage.init(rawValue:))
    }

    static func fromEnvironment() -> AppLanguage {
        environmentOverride ?? .defaultLanguage
    }

    func text(_ key: String) -> String {
        L10n.text(key, language: self)
    }

    func format(_ key: String, _ arguments: CVarArg...) -> String {
        L10n.format(key, language: self, arguments: arguments)
    }

    func agentRole(_ sourceRole: String) -> String {
        switch sourceRole.lowercased() {
        case "research", "研究": return text("role.research")
        case "build", "构建", "打包": return text("role.build")
        case "verify", "验证": return text("role.verify")
        case "write", "编写": return text("role.write")
        default: return sourceRole
        }
    }

    func count(_ value: Int, singularKey: String, pluralKey: String) -> String {
        format(value == 1 ? singularKey : pluralKey, value)
    }

    func sessionCount(_ value: Int) -> String {
        count(value, singularKey: "count.session.one", pluralKey: "count.session.other")
    }

    func agentCount(_ value: Int) -> String {
        count(value, singularKey: "count.agent.one", pluralKey: "count.agent.other")
    }

    func messageCount(_ value: Int) -> String {
        count(value, singularKey: "count.message.one", pluralKey: "count.message.other")
    }

    func subagentCount(_ value: Int) -> String {
        count(value, singularKey: "count.subagent.one", pluralKey: "count.subagent.other")
    }

    func footerSummary(sessionCount: Int, runningCount: Int) -> String {
        format("footer.summary", self.sessionCount(sessionCount), runningCount)
    }
}

enum AppAppearance: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    static let storageKey = "ts.app.appearance"
    static let defaultAppearance: AppAppearance = .system

    var id: String { rawValue }

    var colorScheme: ColorScheme? {
        switch self {
        case .system: return nil
        case .light: return .light
        case .dark: return .dark
        }
    }

    func label(in language: AppLanguage) -> String {
        language.text("appearance.\(rawValue)")
    }

    static var environmentOverride: AppAppearance? {
        ProcessInfo.processInfo.environment["TS_APPEARANCE"]
            .flatMap(AppAppearance.init(rawValue:))
    }
}

@MainActor
final class AppPreferences: ObservableObject {
    @Published var language: AppLanguage {
        didSet {
            guard !usesLanguageEnvironmentOverride else { return }
            defaults.set(language.rawValue, forKey: AppLanguage.storageKey)
        }
    }

    @Published var appearance: AppAppearance {
        didSet {
            guard !usesAppearanceEnvironmentOverride else { return }
            defaults.set(appearance.rawValue, forKey: AppAppearance.storageKey)
        }
    }

    private let defaults: UserDefaults
    private let usesLanguageEnvironmentOverride: Bool
    private let usesAppearanceEnvironmentOverride: Bool

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        usesLanguageEnvironmentOverride = AppLanguage.environmentOverride != nil
        usesAppearanceEnvironmentOverride = AppAppearance.environmentOverride != nil
        language = AppLanguage.environmentOverride
            ?? defaults.string(forKey: AppLanguage.storageKey)
                .flatMap(AppLanguage.init(rawValue:))
            ?? .defaultLanguage
        appearance = AppAppearance.environmentOverride
            ?? defaults.string(forKey: AppAppearance.storageKey)
                .flatMap(AppAppearance.init(rawValue:))
            ?? .defaultAppearance
    }
}

private struct AppLanguageEnvironmentKey: EnvironmentKey {
    static let defaultValue: AppLanguage = .defaultLanguage
}

extension EnvironmentValues {
    var appLanguage: AppLanguage {
        get { self[AppLanguageEnvironmentKey.self] }
        set { self[AppLanguageEnvironmentKey.self] = newValue }
    }
}

enum L10n {
    static func text(_ key: String, language: AppLanguage) -> String {
        localizedFormat(key, language: language)
    }

    static func format(_ key: String, language: AppLanguage, arguments: [CVarArg]) -> String {
        String(
            format: localizedFormat(key, language: language),
            locale: language.locale,
            arguments: arguments
        )
    }

    private static func localizedFormat(_ key: String, language: AppLanguage) -> String {
        let selected = bundle(for: language)
        let value = selected.localizedString(forKey: key, value: nil, table: nil)
        if value != key { return value }

        // A missing translation should never leak a semantic key into the UI.
        // Fall back to the complete English catalog, then to the key in debug.
        let english = bundle(for: .english)
        return english.localizedString(forKey: key, value: key, table: nil)
    }

    private static func bundle(for language: AppLanguage) -> Bundle {
        // SwiftPM normalizes some localization directory names to lowercase
        // (`zh-Hans.lproj` becomes `zh-hans.lproj`) on case-sensitive volumes.
        for name in [language.rawValue, language.rawValue.lowercased()] {
            if let url = Bundle.module.url(forResource: name, withExtension: "lproj"),
               let bundle = Bundle(url: url) {
                return bundle
            }
        }
        return .module
    }
}

extension SessionSummary {
    func displayTitle(in language: AppLanguage) -> String {
        if title.isEmpty || title == "(无标题会话)" || title == "(Untitled session)" {
            return language.text("session.untitled")
        }
        return title
    }
}
