import SwiftUI

enum PanelTab: String, CaseIterable, Identifiable {
    case now = "监控"
    case stats = "统计"
    case history = "历史"
    var id: String { rawValue }

    var index: Int { Self.allCases.firstIndex(of: self) ?? 0 }
}

struct RootView: View {
    @EnvironmentObject private var state: AppState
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
                    options: PanelTab.allCases.map { ($0, $0.rawValue) }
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
        .background {
            ZStack {
                VisualEffectBackground(material: .hudWindow)
                AmbientGlow(agent: state.dominantActiveAgent)
                WindowGlassConfigurator()
            }
            .ignoresSafeArea()
        }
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
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(state.dominantActiveAgent?.lineColor ?? .secondary)
                }
            }
            // The headline is today's tokens — stated in the accessibility
            // label, since the visual "今日" tag was cut as noise.
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("今日 \(state.todayTokens.tokenAbbreviated) tokens")
        }
    }

    private var footer: some View {
        HStack {
            if state.scanning {
                ProgressView().controlSize(.small)
                Text("正在扫描会话…")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
            } else {
                Text("\(state.taskCount) 个会话 · \(state.runningTaskCount) 个运行中")
                    .font(.system(size: 10))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                NSApp.terminate(nil)
            } label: {
                Text("退出")
                    .font(.system(size: 10))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }
}
