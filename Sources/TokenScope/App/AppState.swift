import SwiftUI

/// A task that just left the active set — feeds the "✓ 完成" notice card.
struct CompletionNotice: Identifiable, Equatable {
    var id: String { summary.filePath }
    let summary: SessionSummary
    let at: Date
    /// Fraction under the P50 prediction (positive = cheaper than predicted).
    let underP50: Double?
}

@MainActor
final class AppState: ObservableObject {
    @Published var sessions: [SessionSummary] = []
    @Published var activeTasks: [ActiveTask] = []
    @Published var scanning = true
    @Published var daily: [DailyUsage] = []
    /// Tokens consumed today (sessions attributed to their last-activity day).
    /// Stored, not computed: the menu-bar label reads it on every render.
    @Published var todayTokens: Int = 0
    /// Tasks that finished within the last few seconds (capped, self-pruning).
    @Published var completions: [CompletionNotice] = []

    private let store = UsageStore()

    init() {
        store.onUpdate = { [weak self] snapshot in
            guard let self else { return }
            // Guard every @Published assignment behind equality — the store
            // publishes on a timer and unconditional writes would re-render
            // the whole panel even when nothing moved.
            self.noteCompletions(newActive: snapshot.activeTasks)
            let sorted = snapshot.sessions.sorted {
                ($0.lastTimestamp ?? $0.fileMtime) > ($1.lastTimestamp ?? $1.fileMtime)
            }
            if self.sessions != sorted { self.sessions = sorted }
            if self.activeTasks != snapshot.activeTasks { self.activeTasks = snapshot.activeTasks }
            if self.scanning != snapshot.scanning { self.scanning = snapshot.scanning }
            let daily = Self.computeDaily(from: snapshot.sessions)
            if self.daily != daily { self.daily = daily }
            let cal = Calendar.current
            let today = snapshot.sessions
                .filter { cal.isDateInToday($0.lastTimestamp ?? $0.fileMtime) }
                .reduce(0) { $0 + $1.totalTokens }
            if self.todayTokens != today { self.todayTokens = today }
        }
        store.start()
    }

    /// Render-only: seed a fixed set of active tasks without starting the store,
    /// so `--render` can capture states (e.g. a Codex squad) deterministically.
    init(demoActiveTasks: [ActiveTask]) {
        sessions = demoActiveTasks.map(\.summary)
        activeTasks = demoActiveTasks
        daily = Self.computeDaily(from: sessions)
        todayTokens = Self.todayTotal(sessions)
        scanning = false
    }

    /// `--demo` only: a wholly fabricated world for screen recording.
    ///
    /// Deliberately does NOT call `store.start()`. The demo footage is meant to be
    /// shared, and the real panel shows the operator's private projects, prompts
    /// and spend — so in this mode no transcript is ever opened. Every number on
    /// screen comes from `DemoFixture`.
    ///
    /// It also starts a HEARTBEAT. Seeding the fixture once and leaving it was the
    /// bug that made the first demo footage look like a screenshot: it WAS one.
    /// This app's animations are all data-driven — `MetricNumber` rolls on
    /// `contentTransition(.numericText)`, the sparkline redraws when the curve
    /// grows, the context ring fills as tokens land, and `burnRate` returns nil
    /// unless the newest curve point is fresh. Freeze the data and every one of
    /// them is silent. Nothing was wrong with the animations; nothing was firing.
    init(demo: Void, live: Bool = true) {
        let now = Date()
        sessions = DemoFixture.sessions(now: DemoFixture.historyReferenceDate(relativeTo: now))
        activeTasks = DemoFixture.activeTasks(now: now)
        daily = Self.computeDaily(from: sessions)
        // Finished fixture sessions are anchored before the current day. Live
        // tasks are always “now”, so the launch total stays deterministic while
        // the burn-rate freshness checks still behave like the real product.
        todayTokens = Self.todayTotal(sessions)
            + activeTasks.reduce(0) { $0 + $1.summary.totalTokens }
        // TS_DEMO_WARP=<seconds>: pretend this take began that many seconds into
        // the session. Every take otherwise seeds at the same numbers, so cutting
        // between takes made the always-visible running total JUMP BACKWARD — a
        // continuity error. Warped takes chain into one ascending timeline.
        let warp = ProcessInfo.processInfo.environment["TS_DEMO_WARP"].flatMap(Double.init) ?? 0
        if warp > 0 {
            for i in activeTasks.indices {
                let add = Int(Double(DemoFixture.burnPerMinute(
                    taskId: activeTasks[i].summary.sessionId)) * warp / 60)
                activeTasks[i].summary.totalTokens += add
                activeTasks[i].summary.cacheReadTokens += add
                if let ctx = activeTasks[i].summary.contextTokens,
                   let w = activeTasks[i].summary.contextWindow {
                    activeTasks[i].summary.contextTokens = min(ctx + add / 3, w)
                }
                activeTasks[i].curve = activeTasks[i].curve.map {
                    UsagePoint(time: $0.time, totalTokens: $0.totalTokens + add)
                }
            }
            todayTokens += Int(Double(DemoFixture.totalBurnPerMinute) * warp / 60)
        }
        scanning = false
        if live {
            startDemoHeartbeat()
        }
    }

    private static func todayTotal(_ s: [SessionSummary]) -> Int {
        let cal = Calendar.current
        return s.filter { cal.isDateInToday($0.lastTimestamp ?? $0.fileMtime) }
                .reduce(0) { $0 + $1.totalTokens }
    }

    /// Advances the fabricated world the way `UsageStore` advances the real one:
    /// tokens land, a curve point is appended with a fresh timestamp, context
    /// fills. Fast enough that the roll is continuous, not a stutter.
    private func startDemoHeartbeat() {
        var seed: UInt64 = 0x51ED_C0DE_1234
        func jitter(_ span: Double) -> Double {
            seed ^= seed << 13; seed ^= seed >> 7; seed ^= seed << 17
            return (Double(seed % 2000) / 1000.0 - 1.0) * span      // -span…+span
        }
        let dt = 0.45
        let timer = Timer.scheduledTimer(withTimeInterval: dt, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                let now = Date()
                var tasks = self.activeTasks
                for i in tasks.indices {
                    // Burn for this tick, wobbling so the rate chip has something
                    // to say and the sparkline is not a ruler.
                    let base = Double(DemoFixture.burnPerMinute(taskId: tasks[i].summary.sessionId))
                    let rate = max(base * (1 + jitter(0.35)), base * 0.2)
                    let landed = Int(rate * dt / 60.0)
                    guard landed > 0 else { continue }

                    tasks[i].summary.totalTokens += landed
                    tasks[i].summary.cacheReadTokens += landed
                    tasks[i].summary.lastTimestamp = now
                    if let ctx = tasks[i].summary.contextTokens,
                       let w = tasks[i].summary.contextWindow {
                        // Context creeps toward the ceiling but never past it —
                        // the ring's amber and red are the point of the shot.
                        tasks[i].summary.contextTokens = min(ctx + landed / 3, w)
                    }
                    tasks[i].curve.append(UsagePoint(time: now,
                                                     totalTokens: tasks[i].summary.totalTokens))
                    if tasks[i].curve.count > 48 { tasks[i].curve.removeFirst() }
                }
                self.activeTasks = tasks
                self.todayTokens += tasks.reduce(0) { acc, t in
                    acc + Int(Double(DemoFixture.burnPerMinute(taskId: t.summary.sessionId)) * dt / 60.0)
                }
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        demoHeartbeat = timer
    }

    private var demoHeartbeat: Timer?

    /// Agent of the hottest running task — colors the compact live-rate signal.
    var dominantActiveAgent: AgentKind? {
        activeTasks.max { ($0.burnRate ?? 0) < ($1.burnRate ?? 0) }?.summary.agent
            ?? activeTasks.first?.summary.agent
    }

    /// Sessions counted as tasks: a Codex fan-out's subagents don't each count.
    var taskCount: Int {
        sessions.reduce(0) { $0 + ($1.isSubagent ? 0 : 1) }
    }

    /// Running tasks after folding Codex fan-out (parent + subagents = one).
    var runningTaskCount: Int {
        var keys = Set<String>()
        for t in activeTasks {
            if t.summary.agent == .codex {
                keys.insert(t.summary.parentSessionId ?? t.summary.sessionId)
            } else {
                keys.insert(t.summary.filePath)
            }
        }
        return keys.count
    }

    /// Combined recent burn across running tasks, for the menu-bar label.
    var totalBurnRate: Double {
        activeTasks.compactMap(\.burnRate).reduce(0, +)
    }

    /// Usage inside a window of `days`, shifted back by `periodsAgo` windows
    /// (periodsAgo: 1 = the immediately preceding period, for deltas).
    func tokens(inLastDays days: Int, agent: AgentKind? = nil, periodsAgo: Int = 0) -> (total: Int, output: Int, sessions: Int) {
        // days==1 means "today", i.e. since this morning — not 24h into yesterday.
        let cal = Calendar.current
        let end = cal.date(byAdding: .day, value: -days * periodsAgo, to: cal.startOfDay(for: Date()))!
        let start = cal.date(byAdding: .day, value: -(days - 1), to: end)!
        let endExclusive = cal.date(byAdding: .day, value: 1, to: end)!
        var total = 0, output = 0, count = 0
        for s in sessions {
            guard agent == nil || s.agent == agent else { continue }
            let d = s.lastTimestamp ?? s.fileMtime
            guard d >= start, periodsAgo == 0 ? true : d < endExclusive else { continue }
            total += s.totalTokens
            output += s.outputTokens
            // Tokens include subagents (real spend); the count is per task.
            count += s.isSubagent ? 0 : 1
        }
        return (total, output, count)
    }

    /// Period-over-period change fraction, nil when the base period is empty.
    func tokensDelta(inLastDays days: Int, agent: AgentKind?) -> Double? {
        let cur = tokens(inLastDays: days, agent: agent).total
        let prev = tokens(inLastDays: days, agent: agent, periodsAgo: 1).total
        guard prev > 0 else { return nil }
        return Double(cur - prev) / Double(prev)
    }

    /// API-rate-equivalent cost inside the window. `priced` is false when no
    /// session in the window carried usable pricing data.
    func cost(inLastDays days: Int, agent: AgentKind? = nil) -> (usd: Double, priced: Bool) {
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: -(days - 1), to: cal.startOfDay(for: Date()))!
        var usd = 0.0
        var any = false
        for s in sessions {
            guard agent == nil || s.agent == agent else { continue }
            guard (s.lastTimestamp ?? s.fileMtime) >= start else { continue }
            if let c = Pricing.cost(of: s) {
                usd += c.usd
                any = true
            }
        }
        return (usd, any)
    }

    /// Per-model aggregation inside the window, for the model breakdown card.
    struct ModelStat: Identifiable {
        var id: String { model }
        let model: String
        let agent: AgentKind
        var tokens: Int
        var costUSD: Double?
    }

    func modelStats(inLastDays days: Int) -> [ModelStat] {
        let cal = Calendar.current
        let start = cal.date(byAdding: .day, value: -(days - 1), to: cal.startOfDay(for: Date()))!
        var byModel: [String: ModelStat] = [:]
        for s in sessions {
            guard (s.lastTimestamp ?? s.fileMtime) >= start else { continue }
            guard let usage = s.modelUsage else { continue }
            for (model, t) in usage {
                let total = t.input + t.output + t.cacheRead + t.cacheWrite5m + t.cacheWrite1h
                guard total > 0 else { continue }
                var stat = byModel[model] ?? ModelStat(model: model, agent: s.agent, tokens: 0, costUSD: nil)
                stat.tokens += total
                // opencode records its own cost; attribute it to the session's model.
                if let recorded = s.recordedCostUSD {
                    stat.costUSD = (stat.costUSD ?? 0) + recorded
                } else if let c = Pricing.cost(model: model, tokens: t) {
                    stat.costUSD = (stat.costUSD ?? 0) + c
                }
                byModel[model] = stat
            }
        }
        return byModel.values.sorted { $0.tokens > $1.tokens }
    }

    private func noteCompletions(newActive: [ActiveTask]) {
        let newIds = Set(newActive.map(\.id))
        let now = Date()
        // A task that reappears was never done — retract its notice.
        var next = completions.filter { !newIds.contains($0.id) && now.timeIntervalSince($0.at) <= 10 }
        for old in activeTasks where !newIds.contains(old.id) {
            // Only tasks we actually watched consume count: the curve's first
            // point is the attach-time backfill, so < 2 points means we never
            // saw live growth — startup and flapping sessions stay silent.
            guard old.summary.totalTokens > 0, old.curve.count >= 2 else { continue }
            guard !next.contains(where: { $0.id == old.id }) else { continue }
            var under: Double?
            if let p = old.prediction, p.p50 > 0, old.summary.totalTokens < p.p50 {
                under = 1 - Double(old.summary.totalTokens) / Double(p.p50)
            }
            next.append(CompletionNotice(summary: old.summary, at: now, underP50: under))
        }
        if next.count > 3 { next.removeFirst(next.count - 3) }
        if next != completions { completions = next }
    }

    func dismissCompletion(_ id: String) {
        completions.removeAll { $0.id == id }
    }

    private static func computeDaily(from sessions: [SessionSummary]) -> [DailyUsage] {
        let cal = Calendar.current
        let cutoff = cal.date(byAdding: .day, value: -35, to: cal.startOfDay(for: Date()))!
        var byKey: [String: DailyUsage] = [:]
        for s in sessions {
            let date = s.lastTimestamp ?? s.fileMtime
            guard date >= cutoff else { continue }
            let day = cal.startOfDay(for: date)
            let key = "\(day.timeIntervalSince1970)-\(s.agent.rawValue)"
            var d = byKey[key] ?? DailyUsage(day: day, agent: s.agent, totalTokens: 0, outputTokens: 0, sessionCount: 0)
            d.totalTokens += s.totalTokens
            d.outputTokens += s.outputTokens
            d.sessionCount += 1
            byKey[key] = d
        }
        return byKey.values.sorted { $0.day < $1.day }
    }
}
