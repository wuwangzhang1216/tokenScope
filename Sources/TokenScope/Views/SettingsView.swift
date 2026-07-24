import SwiftUI

struct TokenScopeSettingsView: View {
    @EnvironmentObject private var preferences: AppPreferences
    @Environment(\.appLanguage) private var language

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .firstTextBaseline) {
                Wordmark(size: 16, ink: Theme.textPrimary)
                Spacer()
                Text(language.text("settings.title"))
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
            }

            Text(language.text("settings.subtitle"))
                .font(.system(size: 11))
                .foregroundStyle(Theme.textSecondary)

            VStack(spacing: 0) {
                settingsRow(
                    title: language.text("settings.appearance"),
                    description: language.text("settings.appearance.description")
                ) {
                    Picker("", selection: $preferences.appearance) {
                        ForEach(AppAppearance.allCases) { option in
                            Text(option.label(in: language)).tag(option)
                        }
                    }
                }

                Rectangle()
                    .fill(Surface.hairline)
                    .frame(height: 0.5)
                    .padding(.leading, 16)

                settingsRow(
                    title: language.text("settings.language"),
                    description: language.text("settings.language.description")
                ) {
                    Picker("", selection: $preferences.language) {
                        ForEach(AppLanguage.allCases) { option in
                            Text(option.autonym).tag(option)
                        }
                    }
                }
            }
            .background(Surface.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Surface.hairline, lineWidth: 0.5)
            }
        }
        .padding(24)
        .frame(width: 410, height: 260)
        .foregroundStyle(Theme.textPrimary)
        .background(Surface.canvas)
    }

    private func settingsRow<Control: View>(
        title: String,
        description: String,
        @ViewBuilder control: () -> Control
    ) -> some View {
        HStack(alignment: .center, spacing: 18) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 12, weight: .medium))
                Text(description)
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            control()
                .labelsHidden()
                .frame(width: 132)
        }
        .padding(.horizontal, 16)
        .frame(minHeight: 64)
    }
}
