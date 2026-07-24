import AppKit
import SwiftUI

/// `TokenScope --render <dir>` — headless UI verification: renders each panel tab
/// in a real window once the scan completes and writes PNGs to <dir>.
/// Uses NSView.cacheDisplay, so no screen-recording permission is needed
/// (material blur approximates; layout/data are exact).
@MainActor
func runRenderMode(outputDir: String) {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    // The app delegate never runs in render mode, so Inter must be registered
    // here too — otherwise every verification screenshot silently shows the
    // fallback font and the type is never actually checked.
    BrandFont.register()
    // TS_APPEARANCE=light|dark forces the appearance for verification runs.
    if let forced = ProcessInfo.processInfo.environment["TS_APPEARANCE"] {
        app.appearance = NSAppearance(named: forced == "light" ? .aqua : .darkAqua)
    }
    // TS_OVERVIEW=1/0 forces the monitor density on/off for verification runs.
    if let v = ProcessInfo.processInfo.environment["TS_OVERVIEW"] {
        UserDefaults.standard.set(v == "1", forKey: "ts.monitor.overview")
    }
    let language = AppLanguage.fromEnvironment()
    try? FileManager.default.createDirectory(atPath: outputDir, withIntermediateDirectories: true)

    // TS_DEMO_DATA=1 provides the complete, frozen fixture for reproducible
    // Monitor, Stats, History, and session-detail launch assets.
    let demoData = ProcessInfo.processInfo.environment["TS_DEMO_DATA"] == "1"
    // TS_DEMO_SQUAD=1 seeds a Codex fan-out (parent + subagents) so the squad
    // card renders deterministically without a live concurrent fan-out.
    let demoSquad = ProcessInfo.processInfo.environment["TS_DEMO_SQUAD"] == "1"
    let state: AppState
    if demoSquad {
        state = AppState(demoActiveTasks: makeDemoSquad())
    } else if demoData {
        state = AppState(demo: (), live: false)
    } else {
        state = AppState()
    }
    var windows: [NSWindow] = []
    var settingsWindow: NSWindow?

    func snapshot(window: NSWindow, to path: String) {
        guard let view = window.contentView else { return }
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return }
        view.cacheDisplay(in: view.bounds, to: rep)
        if let data = rep.representation(using: .png, properties: [:]) {
            try? data.write(to: URL(fileURLWithPath: path))
        }
    }

    func renderAll() {
        for tab in PanelTab.allCases {
            let window = NSWindow(
                contentRect: NSRect(x: 300, y: 300, width: 400, height: 640),
                styleMask: [.borderless], backing: .buffered, defer: false
            )
            window.isOpaque = false
            window.backgroundColor = .clear
            window.contentView = NSHostingView(
                rootView: RootView(initialTab: tab)
                    .environmentObject(state)
                    .environment(\.appLanguage, language)
                    .environment(\.locale, language.locale)
            )
            window.orderFrontRegardless()
            windows.append(window)
        }
        if ProcessInfo.processInfo.environment["TS_RENDER_SETTINGS"] == "1" {
            let preferences = AppPreferences()
            let window = NSWindow(
                contentRect: NSRect(x: 300, y: 300, width: 410, height: 260),
                styleMask: [.borderless], backing: .buffered, defer: false
            )
            window.isOpaque = true
            window.backgroundColor = .windowBackgroundColor
            window.contentView = NSHostingView(
                rootView: TokenScopeSettingsView()
                    .environmentObject(preferences)
                    .environment(\.appLanguage, language)
                    .environment(\.locale, language.locale)
                    .preferredColorScheme(preferences.appearance.colorScheme)
                    .background(Surface.canvas)
            )
            window.orderFrontRegardless()
            settingsWindow = window
        }
        // Give SwiftUI a beat to lay out charts and lists before capturing.
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) {
            for (i, tab) in PanelTab.allCases.enumerated() {
                snapshot(window: windows[i], to: "\(outputDir)/tab-\(tab.fileName).png")
            }
            if let settingsWindow {
                snapshot(window: settingsWindow, to: "\(outputDir)/settings.png")
            }
            print("rendered \(PanelTab.allCases.count) tabs to \(outputDir)")
            exit(0)
        }
    }

    var attempts = 0
    func waitForScan() {
        attempts += 1
        if demoSquad || demoData || !state.scanning || attempts > 240 {
            renderAll()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 1) { waitForScan() }
        }
    }
    DispatchQueue.main.asyncAfter(deadline: .now() + 1) { waitForScan() }

    app.run()
}

/// A fabricated Codex fan-out for `--render TS_DEMO_SQUAD=1`: one parent
/// coordinator plus three subagents, all live, sharing the same task.
@MainActor
private func makeDemoSquad() -> [ActiveTask] {
    let now = Date()
    let parentId = "7a074f3f0f88cc12"

    func summary(id: String, role: String?, isSub: Bool, tokens: Int, ctx: Int) -> SessionSummary {
        SessionSummary(
            agent: .codex, sessionId: id,
            filePath: "demo://\(id)",
            projectName: "python-course",
            cwd: "/Users/demo/python-course",
            title: "Build a practical Python course from leading university curricula",
            model: "gpt-5.6-sol",
            firstTimestamp: now.addingTimeInterval(-1800),
            lastTimestamp: now,
            inputTokens: tokens / 20, outputTokens: tokens / 900,
            cacheReadTokens: tokens - tokens / 20 - tokens / 900,
            cacheCreationTokens: 0, totalTokens: tokens,
            messageCount: 40, contextTokens: ctx, contextWindow: 258_400,
            modelUsage: ["gpt-5.6-sol": ModelTokens(input: tokens / 20, output: tokens / 900,
                                                    cacheRead: tokens - tokens / 20 - tokens / 900)],
            recordedCostUSD: nil,
            parentSessionId: isSub ? parentId : nil,
            isSubagent: isSub, agentRole: role,
            fileSize: 0, fileMtime: now
        )
    }

    func task(_ s: SessionSummary, burn: Int) -> ActiveTask {
        var curve: [UsagePoint] = []
        let base = s.totalTokens - burn * 4
        for i in 0..<8 {
            curve.append(UsagePoint(time: now.addingTimeInterval(Double(-14 + i * 2)),
                                    totalTokens: base + burn * i / 2))
        }
        curve.append(UsagePoint(time: now, totalTokens: s.totalTokens))
        return ActiveTask(summary: s, curve: curve,
                          prediction: Prediction(p50: s.totalTokens + 25_000_000,
                                                 p25: s.totalTokens + 5_000_000,
                                                 p90: s.totalTokens + 130_000_000,
                                                 sampleCount: 47))
    }

    return [
        task(summary(id: parentId, role: nil, isSub: false, tokens: 244_700_000, ctx: 152_000), burn: 900_000),
        task(summary(id: "3534f92cb5d1", role: "research", isSub: true, tokens: 244_900_000, ctx: 144_000), burn: 820_000),
        task(summary(id: "954d0a4921e7", role: "build", isSub: true, tokens: 244_000_000, ctx: 138_000), burn: 540_000),
        task(summary(id: "b382f203db44", role: "write", isSub: true, tokens: 241_100_000, ctx: 141_000), burn: 700_000),
    ]
}

extension PanelTab {
    var fileName: String {
        switch self {
        case .now: return "now"
        case .stats: return "stats"
        case .history: return "history"
        }
    }
}
