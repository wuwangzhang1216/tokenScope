import SwiftUI

enum PanelTab: String, CaseIterable, Identifiable {
    case now
    case stats
    case history
    var id: String { rawValue }

    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }

    func label(in language: AppLanguage) -> String {
        switch self {
        case .now: return language.text("tab.monitor")
        case .stats: return language.text("tab.stats")
        case .history: return language.text("tab.history")
        }
    }
}

struct RootView: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.appLanguage) private var language
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var tab: PanelTab
    /// +1 when moving right in the tab row, -1 left — drives the push direction.
    @State private var direction: Int = 1

    init(initialTab: PanelTab = .now) {
        _tab = State(initialValue: initialTab)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .padding(.horizontal, 14)
                .padding(.top, 12)
                .padding(.bottom, 10)

            HStack {
                Spacer()
                CapsuleSegmented(
                    selection: Binding(
                        get: { tab },
                        set: { new in
                            direction = new.index >= tab.index ? 1 : -1
                            tab = new
                        }
                    ),
                    options: PanelTab.allCases.map { ($0, $0.label(in: language)) }
                )
                Spacer()
            }
            .padding(.bottom, 10)

            Rectangle().fill(Surface.hairline).frame(height: 0.5)

            ZStack {
                switch tab {
                case .now: NowTab(onShowStats: { switchTab(.stats) })
                case .stats: StatsTab()
                case .history: HistoryTab()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Surface.canvas)
            .transition(reduceMotion ? .opacity : .asymmetric(
                insertion: .offset(x: CGFloat(direction) * 24).combined(with: .opacity),
                removal: .offset(x: CGFloat(-direction) * 24).combined(with: .opacity)
            ))
            .id(tab)
            .animation(Motion.pop, value: tab)
            // Demo choreography only; inert unless --demo. See DemoMode.swift.
            .onReceive(NotificationCenter.default.publisher(for: Demo.setTab)) { n in
                if let t = n.object as? PanelTab { switchTab(t) }
            }

            Rectangle().fill(Surface.hairline).frame(height: 0.5)
            footer
                .padding(.horizontal, 14)
                .padding(.vertical, 4)
        }
        .frame(width: 400, height: 640)
        .foregroundStyle(Theme.textPrimary)
        .background(Surface.main)
    }

    private func switchTab(_ new: PanelTab) {
        direction = new.index >= tab.index ? 1 : -1
        withAnimation(Motion.pop) { tab = new }
    }

    private var header: some View {
        HStack(alignment: .firstTextBaseline) {
            Wordmark()
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                MetricNumber(value: state.todayTokens, size: 22)
                if state.totalBurnRate > 0 {
                    Text("\(Int(state.totalBurnRate).tokenAbbreviated)/min")
                        .font(.system(size: 10, weight: .medium, design: .default))
                        .monospacedDigit()
                        .foregroundStyle(state.dominantActiveAgent?.lineColor ?? Theme.textSecondary)
                }
            }
            // The headline is today's tokens — stated in the accessibility
            // label, since the visual "今日" tag was cut as noise.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(
                language.format("a11y.today_tokens", state.todayTokens.tokenAbbreviated)
            )
        }
    }

    private var footer: some View {
        HStack {
            if state.scanning {
                ProgressView().controlSize(.small)
                Text(language.text("footer.scanning"))
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textSecondary)
            } else {
                Text(language.footerSummary(
                    sessionCount: state.taskCount,
                    runningCount: state.runningTaskCount
                ))
                    .font(.system(size: 10))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
            }
            Spacer()

            SettingsLink {
                Image(systemName: "gearshape")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .frame(width: 25, height: 25)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(language.text("app.settings"))
            .accessibilityLabel(language.text("app.settings"))

            Button {
                NSApp.terminate(nil)
            } label: {
                Text(language.text("app.quit"))
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}
