import AppKit
import SwiftUI

/// `TokenScope --demo <scene>` — drives the panel through a scripted take while
/// the screen is recorded, then exits. One scene per take.
///
/// Why the app drives itself rather than a robot clicking it: this is a menu bar
/// app with `.accessory` activation policy, so macOS never exposes it to the
/// automation allowlist — it cannot be granted, therefore it cannot be clicked.
/// Driving from inside is also better footage: every transition is the view's own
/// SwiftUI animation, hit on the exact frame, identical on every take.
///
/// The views and the transitions are real. THE DATA IS FABRICATED — see
/// DemoFixture. A recording of the real panel is a recording of the operator's
/// private projects, prompts and spend, and this footage is meant to leave the
/// machine. `AppState.init(demo:)` never starts the store, so no transcript is
/// ever opened while this runs.
enum Demo {
    /// Every hook is inert unless `--demo` was passed. Nothing here changes how
    /// the shipped app behaves.
    static var isActive = false

    static let setTab = Notification.Name("ts.demo.setTab")
    static let setStatsDays = Notification.Name("ts.demo.setStatsDays")
    static let setStatsAgent = Notification.Name("ts.demo.setStatsAgent")
    static let setSearch = Notification.Name("ts.demo.setSearch")
    static let setSelected = Notification.Name("ts.demo.setSelected")
    static let setExpandedIndex = Notification.Name("ts.demo.setExpandedIndex")
    static let scrollNow = Notification.Name("ts.demo.scrollNow")
    static let scrollStats = Notification.Name("ts.demo.scrollStats")
    static let scrollHistory = Notification.Name("ts.demo.scrollHistory")

    static func post(_ name: Notification.Name, _ object: Any? = nil) {
        NotificationCenter.default.post(name: name, object: object)
    }
}



/// The demo's visible hand. Every state change in the film is preceded by this
/// cursor travelling to the control and pulsing — the difference between a UI
/// that demonstrates itself and one that looks haunted. Coordinates are in the
/// panel's own 400x640 space; the overlay lives inside the scaled stage, so it
/// magnifies with the panel and stays razor-sharp.
@MainActor
final class DemoCursor: ObservableObject {
    static let shared = DemoCursor()
    @Published var pos = CGPoint(x: 430, y: 660)     // parked just off-panel
    @Published var pulse = 0                          // increments per click
    @Published var visible = false

    func move(to p: CGPoint, over d: Double) {
        withAnimation(.easeInOut(duration: d)) { pos = p }
    }
    func click() {
        withAnimation(.easeOut(duration: 0.28)) { pulse += 1 }
    }
}

struct DemoCursorOverlay: View {
    static let lightFilm = ProcessInfo.processInfo.environment["TS_APPEARANCE"] == "light"
    @ObservedObject private var c = DemoCursor.shared
    @State private var ripple: CGFloat = 0
    @State private var rippleAt = CGPoint.zero

    var body: some View {
        ZStack {
            Circle()
                .stroke((Self.lightFilm ? Color.black : Color.white).opacity(Double(1 - ripple) * 0.6), lineWidth: 2)
                .frame(width: 14, height: 14)
                .scaleEffect(0.6 + ripple * 2.6)
                .position(rippleAt)
                .opacity(ripple > 0 && ripple < 1 ? 1 : 0)
            // the arrow, inverted per appearance so it reads on both films:
            // white-on-dark for the ink field, black-on-light for the cloud one
            Image(systemName: "cursorarrow")
                .font(.system(size: 19, weight: .semibold))
                .foregroundStyle(Self.lightFilm ? Color.black : Color.white)
                .shadow(color: Self.lightFilm ? .white.opacity(0.95) : .black.opacity(0.9), radius: 1.2)
                .shadow(color: Self.lightFilm ? .white.opacity(0.6) : .black.opacity(0.5), radius: 3)
                .position(x: c.pos.x + 6, y: c.pos.y + 9)
        }
        .opacity(c.visible ? 1 : 0)
        .allowsHitTesting(false)
        .animation(.easeIn(duration: 0.3), value: c.visible)
        .onChange(of: c.pulse) { _, _ in
            rippleAt = c.pos
            ripple = 0.01
            withAnimation(.easeOut(duration: 0.45)) { ripple = 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { ripple = 0 }
        }
    }
}

/// One beat: at `at` seconds from roll, do `action`.
private struct Beat {
    let at: Double
    let note: String
    let action: @MainActor () -> Void
}

/// A take. Scenes exist so the edit has COVERAGE — a hero hold, a fast feature
/// beat, and a macro of the same moment can be cut together. One long take gives
/// an editor nothing to cut to.
enum DemoScene: String, CaseIterable {
    /// Full feature tour, mid-shot. The spine of an edit.
    case tour
    /// A hold on the monitor: numbers roll, sparklines push, rings sit. B-roll.
    case monitor
    /// The density toggle, back and forth — the collapse is the app's best move.
    case density
    /// The Codex fan-out: parent and subagents on one squad card.
    case squad
    /// Stats: accordion, per-model cost, 30-day chart, heatmap.
    case stats
    /// History: live search, then drill into a session.
    case history
    /// 2x macro of the monitor — card detail at pixel scale, for cutaways.
    case macro
    /// The menu bar item alone: the app's everyday face.
    case menubar
    /// The opening plate for R3: overview at rest, data ticking, no interactions.
    case intro

    /// Framing at rest. Everything is shot at 2x now, not just the macro: a 1x
    /// plate has no room to be reframed, which is what forced the first cut to sit
    /// still. The macro goes tighter still.
    var zoom: CGFloat { self == .macro ? 2.6 : 2.0 }

    /// How far the camera creeps over the take, and from where. Small numbers —
    /// a push you notice is a push that is too big.
    // Zero, everywhere. The launch-film study was unambiguous (rule M1): within
    // a shot the camera is LOCKED — the content moves, the frame does not. All
    // three companies cut between stable framings and never zoom continuously.
    // The dynamism is the live data inside a still frame; the baked-in push was
    // my own invention and it broke the grammar.
    var push: CGFloat { 0 }

    var anchor: UnitPoint {
        switch self {
        case .squad:   return .init(x: 0.5, y: 0.38)   // onto the fan-out card
        case .macro:   return .init(x: 0.5, y: 0.42)   // onto the live numbers
        case .history: return .init(x: 0.5, y: 0.30)   // onto the search field
        default:       return .center
        }
    }

    var runtime: Double {
        switch self {
        case .tour: return 42
        case .intro: return 7
        case .monitor: return 17
        case .density: return 16
        case .squad: return 9
        case .stats: return 14
        case .history: return 15
        case .macro: return 15
        case .menubar: return 12
        }
    }
}


/// The panel on its stage, with the camera move baked into the take.
///
/// Why the move happens at capture and not in post: a locked-off 1x plate can only
/// be pushed into by cropping, which eats resolution — so the first cut did not
/// dare move, and read as a slideshow. Animating `scaleEffect` here re-renders the
/// view at the new size through SwiftUI, so the type stays sharp at every step,
/// and the take arrives already alive.
private struct DemoStage: View {
    let state: AppState
    /// Framing at rest. 2 = the panel is captured at twice its logical size, which
    /// is what buys the edit room to reframe without upscaling.
    let zoom: CGFloat
    /// How much further the camera creeps over the take, as a fraction.
    let push: CGFloat
    let duration: Double
    let anchor: UnitPoint

    @State private var t: CGFloat = 0

    var body: some View {
        ZStack {
            RootView().environmentObject(state)
            DemoCursorOverlay()
        }
        .frame(width: 400, height: 640)
        .scaleEffect(zoom * (1 + push * t), anchor: anchor)
            .frame(width: 400 * zoom, height: 640 * zoom, alignment: .center)
            .onAppear {
                // Slow, monotone, no bounce. A product panel is not a toy; the move
                // should be felt rather than noticed.
                withAnimation(.easeOut(duration: duration)) { t = 1 }
            }
    }
}

@MainActor
func runDemoMode(scene: DemoScene) {
    Demo.isActive = true
    let app = NSApplication.shared
    BrandFont.register()
    let language = AppLanguage.fromEnvironment()

    let dark = ProcessInfo.processInfo.environment["TS_APPEARANCE"] != "light"
    app.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)

    // Fabricated world. Never the operator's sessions.
    let state = AppState(demo: ())

    if scene == .menubar {
        runMenuBarScene(app: app)
        return
    }

    // .regular so the window is ordinary and focusable for the take. The shipped
    // app is untouched — this path only runs under --demo.
    app.setActivationPolicy(.regular)

    let screen = NSScreen.main!.frame
    let zoom = scene.zoom
    let grown = zoom * (1 + scene.push)
    // The frame must hold the panel at its FINAL pushed size, or the move clips —
    // but it must also FIT THE SCREEN. At 2.6x the panel is 1830pt tall against a
    // 1440pt display: the first macro take ran off both ends and recorded a
    // clipped region at negative y. A macro is a tight framing on a detail, so it
    // gets a window smaller than the magnified panel and shows part of it.
    let want = CGSize(width: (400 * grown).rounded(.up), height: (640 * grown).rounded(.up))
    let size = CGSize(width: min(want.width, screen.width - 80),
                      height: min(want.height, screen.height - 80))
    let origin = CGPoint(x: (screen.width - size.width) / 2,
                         y: (screen.height - size.height) / 2)

    // Opaque backdrop over the whole screen. Without it the frosted material
    // samples the real desktop, and the margin around the panel in frame shows
    // whatever is actually open — both leak the operator's screen into footage
    // meant to be shared.
    let backdrop = NSWindow(contentRect: screen, styleMask: [.borderless],
                            backing: .buffered, defer: false)
    backdrop.isOpaque = true
    backdrop.backgroundColor = dark
        ? NSColor(srgbRed: 0x14 / 255, green: 0x14 / 255, blue: 0x14 / 255, alpha: 1)
        : NSColor(srgbRed: 0xF6 / 255, green: 0xF6 / 255, blue: 0xF6 / 255, alpha: 1)
    // Above the Dock and the menu bar, not merely .floating. The Dock's window
    // level is 20 and .floating is 3, so a floating backdrop does not cover it —
    // the macro take, whose crop reached the bottom of the screen, recorded the
    // operator's actual Dock. Anything that can appear in frame must be under this.
    backdrop.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)) - 1)
    backdrop.orderFrontRegardless()

    // Nothing is being clicked — a cursor parked in frame reads as a mistake.
    CGWarpMouseCursorPosition(CGPoint(x: screen.width - 4, y: screen.height - 4))

    let window = NSWindow(contentRect: NSRect(origin: origin, size: size),
                          styleMask: [.borderless], backing: .buffered, defer: false)
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = true
    window.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.screenSaverWindow)))
    window.contentView = NSHostingView(
        rootView: DemoStage(state: state, zoom: zoom, push: scene.push,
                            duration: scene.runtime, anchor: scene.anchor)
            .environment(\.appLanguage, language)
            .environment(\.locale, language.locale)
            .frame(width: size.width, height: size.height)
            .clipped()
    )
    window.orderFrontRegardless()

    let top = screen.height - origin.y - size.height
    print("DEMO_RECT \(Int(origin.x)) \(Int(top)) \(Int(size.width)) \(Int(size.height))")
    // Recording handshake: the capture script starts only after the opaque
    // stage and product window are fully present. Beats begin after a fixed
    // preroll, so every take has a stable source time zero and safe handles.
    print("DEMO_READY \(scene.rawValue)")
    fflush(stdout)

    let script = beats(for: scene)

    var started = false
    func start() {
        guard !started else { return }
        started = true
        app.activate(ignoringOtherApps: true)
        print("DEMO_START \(scene.rawValue)")
        fflush(stdout)
        for b in script {
            DispatchQueue.main.asyncAfter(deadline: .now() + b.at) {
                MainActor.assumeIsolated {
                    print("DEMO_BEAT \(String(format: "%.1f", b.at)) \(b.note)")
                    fflush(stdout)
                    b.action()
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + scene.runtime) {
            print("DEMO_END")
            fflush(stdout)
            exit(0)
        }
    }
    // The fixture is synchronous; one fixed preroll lets SwiftUI finish layout
    // and gives the recorder enough time to begin before the first beat.
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { start() }
    app.run()
}

@MainActor
private func beats(for scene: DemoScene) -> [Beat] {
    let d = UserDefaults.standard
    func detail() { d.set(false, forKey: "ts.monitor.overview") }
    func overview() { d.set(true, forKey: "ts.monitor.overview") }
    func sort(_ s: MonitorSort) { d.set(s.rawValue, forKey: "ts.monitor.sort") }
    let cur = DemoCursor.shared

    // Panel-local control positions (400x640 space), read off rendered frames.
    let tabStats   = CGPoint(x: 200, y: 72)
    let tabHistory = CGPoint(x: 253, y: 72)
    let sorter     = CGPoint(x: 52,  y: 122)
    let btnDetail  = CGPoint(x: 352, y: 122)
    let btnOverview = CGPoint(x: 296, y: 122)
    let firstRow   = CGPoint(x: 200, y: 152)
    let searchBox  = CGPoint(x: 200, y: 122)
    let backBtn    = CGPoint(x: 34,  y: 108)
    let secondCard = CGPoint(x: 200, y: 500)
    let periodBtn  = CGPoint(x: 52,  y: 118)

    switch scene {
    case .intro:
        // The R3 plate: overview at rest. The heartbeat is the only motion.
        return [.init(at: 0, note: "overview, ticking") {
            overview(); sort(.recent); cur.visible = false
            Demo.post(Demo.setExpandedIndex, nil); Demo.post(Demo.setTab, PanelTab.now)
        }]

    case .monitor:
        // The interaction medley: the hand toggles density, changes the sort,
        // scrolls the list, folds it back. Every state change has a cursor on it.
        return [
            .init(at: 0, note: "overview") {
                overview(); sort(.recent); Demo.post(Demo.setExpandedIndex, nil)
                Demo.post(Demo.setTab, PanelTab.now)
                cur.pos = CGPoint(x: 430, y: 500); cur.visible = true
            },
            .init(at: 1.2, note: "cursor -> 详情") { cur.move(to: btnDetail, over: 1.0) },
            .init(at: 2.5, note: "CLICK: detail mode") { cur.click(); detail() },
            .init(at: 4.6, note: "cursor -> sorter") { cur.move(to: sorter, over: 1.0) },
            .init(at: 5.9, note: "CLICK: sort by tokens — list reorders") { cur.click(); sort(.tokens) },
            .init(at: 7.6, note: "cursor drifts mid-list") { cur.move(to: CGPoint(x: 210, y: 360), over: 0.8) },
            .init(at: 8.6, note: "SCROLL down") { Demo.post(Demo.scrollNow, "bottom") },
            .init(at: 11.2, note: "SCROLL back") { Demo.post(Demo.scrollNow, "top") },
            .init(at: 13.2, note: "cursor -> 概览") { cur.move(to: btnOverview, over: 0.9) },
            .init(at: 14.4, note: "CLICK: fold away") { cur.click(); overview() },
        ]

    case .squad:
        return [
            .init(at: 0, note: "overview, squad on top") {
                overview(); sort(.tokens); Demo.post(Demo.setExpandedIndex, nil)
                Demo.post(Demo.setTab, PanelTab.now)
                cur.pos = CGPoint(x: 430, y: 400); cur.visible = true
            },
            .init(at: 1.4, note: "cursor -> squad row") { cur.move(to: firstRow, over: 0.9) },
            .init(at: 2.6, note: "CLICK: the squad unfolds") { cur.click(); Demo.post(Demo.setExpandedIndex, 0) },
            .init(at: 5.5, note: "cursor rests right") { cur.move(to: CGPoint(x: 370, y: 420), over: 0.9) },
        ]

    case .stats:
        // Starts on the monitor so the tab switch itself is ON CAMERA.
        return [
            .init(at: 0, note: "monitor overview") {
                overview(); sort(.recent); Demo.post(Demo.setExpandedIndex, nil)
                Demo.post(Demo.setTab, PanelTab.now)
                cur.pos = CGPoint(x: 430, y: 300); cur.visible = true
            },
            .init(at: 1.0, note: "cursor -> 统计 tab") { cur.move(to: tabStats, over: 0.9) },
            .init(at: 2.2, note: "CLICK: push to stats") { cur.click(); Demo.post(Demo.setTab, PanelTab.stats) },
            .init(at: 4.2, note: "cursor -> second agent") { cur.move(to: secondCard, over: 0.9) },
            // Expand Grok when present so the new agent is visible on the stats plate.
            .init(at: 5.4, note: "CLICK: accordion opens") { cur.click(); Demo.post(Demo.setStatsAgent, AgentKind.grok) },
            .init(at: 7.4, note: "cursor -> period") { cur.move(to: periodBtn, over: 0.9) },
            .init(at: 8.6, note: "CLICK: 30 days — chart + heatmap") { cur.click(); Demo.post(Demo.setStatsDays, 30) },
            .init(at: 10.6, note: "SCROLL to the heatmap") { Demo.post(Demo.scrollStats, "bottom") },
        ]

    case .history:
        return [
            .init(at: 0, note: "stats page (came from there)") {
                Demo.post(Demo.setStatsDays, 7); Demo.post(Demo.setTab, PanelTab.stats)
                cur.pos = CGPoint(x: 430, y: 300); cur.visible = true
            },
            .init(at: 1.0, note: "cursor -> 历史 tab") { cur.move(to: tabHistory, over: 0.9) },
            .init(at: 2.2, note: "CLICK: history") { cur.click(); Demo.post(Demo.setTab, PanelTab.history) },
            .init(at: 3.6, note: "cursor -> search") { cur.move(to: searchBox, over: 0.8) },
            .init(at: 4.6, note: "CLICK, then type") { cur.click() },
            .init(at: 4.9, note: "t") { Demo.post(Demo.setSearch, "t") },
            .init(at: 5.05, note: "to") { Demo.post(Demo.setSearch, "to") },
            .init(at: 5.2, note: "tok") { Demo.post(Demo.setSearch, "tok") },
            .init(at: 5.35, note: "toke") { Demo.post(Demo.setSearch, "toke") },
            .init(at: 5.5, note: "token — the list filters live") { Demo.post(Demo.setSearch, "token") },
            .init(at: 7.2, note: "cursor -> first result") { cur.move(to: CGPoint(x: 200, y: 185), over: 0.9) },
            .init(at: 8.4, note: "CLICK: drill into the session") { cur.click(); Demo.post(Demo.setSelected, 0) },
            .init(at: 11.4, note: "cursor -> back") { cur.move(to: backBtn, over: 0.9) },
            .init(at: 12.6, note: "CLICK: push back out") { cur.click(); Demo.post(Demo.setSelected, nil) },
        ]

    case .density:
        return [
            .init(at: 0, note: "detail") { detail(); sort(.recent); Demo.post(Demo.setTab, PanelTab.now) },
            .init(at: 2.4, note: "fold") { overview() },
            .init(at: 4.6, note: "unfold") { detail() },
            .init(at: 7.0, note: "fold") { overview() },
            .init(at: 9.0, note: "unfold") { detail() },
            .init(at: 11.4, note: "re-sort") { sort(.context) },
            .init(at: 13.6, note: "fold") { overview() },
        ]

    case .tour, .macro, .menubar:
        return []
    }
}

/// The menu bar item alone — the app's everyday face, and the one surface no
/// render harness can reach.
///
/// Builds its own NSStatusItem rather than going through MenuBarExtra: this take
/// needs fabricated numbers, and it must not depend on the shipped app running.
@MainActor
private func runMenuBarScene(app: NSApplication) {
    app.setActivationPolicy(.accessory)

    let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    item.button?.image = BrandMark.menuBarImage()
    item.button?.imagePosition = .imageLeading
    item.button?.font = .monospacedDigitSystemFont(ofSize: 11, weight: .medium)

    // The SAME world as the panel: base total, and the rate as the sum of the
    // fixture's task burns. The first version had its own counter at ~18x the
    // panel's rate — which put two contradictory numbers in the same frame the
    // moment the strip and the panel were composited together.
    let warp = ProcessInfo.processInfo.environment["TS_DEMO_WARP"].flatMap(Double.init) ?? 0
    let baseRate = Double(DemoFixture.totalBurnPerMinute)
    var today = 18_070_000 + Int(baseRate * warp / 60)
    var rate = baseRate
    var seed: UInt64 = 0xA17E_5EED

    func jitter() -> Double {
        seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
        return Double(seed % 30_000) - 14_000
    }

    func render() {
        item.button?.title = " \(today.tokenAbbreviated) \(Int(rate).tokenAbbreviated)/m"
    }
    render()

    // The rect must be read AFTER the status bar lays the item out — and the
    // recorder waits for DEMO_START, so both prints live in the same delayed
    // block. (The number-rewrite dropped this block; both menubar takes came
    // back as garbage crops until it was restored.)
    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
        MainActor.assumeIsolated {
            if let f = item.button?.window?.frame, f.height > 1 {
                let screen = NSScreen.main!.frame
                let top = screen.height - f.maxY
                print("MENUBAR_RECT \(Int(f.origin.x)) \(Int(top)) \(Int(f.width)) \(Int(f.height))")
            } else {
                print("MENUBAR_RECT unavailable")
            }
            print("DEMO_START menubar")
            fflush(stdout)
        }
    }

    let tick = Timer.scheduledTimer(withTimeInterval: 0.3, repeats: true) { _ in
        MainActor.assumeIsolated {
            today += Int(rate * 0.3 / 60)
            rate = min(max(rate + jitter(), baseRate * 0.6), baseRate * 1.5)
            render()
        }
    }
    RunLoop.main.add(tick, forMode: .common)

    DispatchQueue.main.asyncAfter(deadline: .now() + DemoScene.menubar.runtime) {
        print("DEMO_END")
        fflush(stdout)
        exit(0)
    }
    app.run()
}
