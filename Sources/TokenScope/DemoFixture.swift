import Foundation

/// Wholly fabricated data for `--demo`.
///
/// The demo recording is meant to be shared, and a screen recording of the real
/// panel is a screen recording of the operator's private work: project names,
/// prompt titles, spend. None of that should leave the machine, so the tour runs
/// on invented projects, invented tasks and invented numbers.
///
/// Nothing here reads the disk. `AppState.init(demo:)` never starts `UsageStore`,
/// so no real transcript is opened, parsed, or displayed while this is on.
///
/// Model names are real (they are public rate-card identifiers, not user data);
/// everything else — projects, titles, counts, timings — is made up.
enum DemoFixture {
    /// Anchor finished demo sessions to the start of the current local day.
    ///
    /// Using the wall-clock instant here made the number of sessions that fell
    /// into “today” change throughout the morning. Active tasks still use the
    /// real current instant so burn-rate freshness remains realistic, while
    /// completed history always ends before today and produces stable totals.
    static func historyReferenceDate(relativeTo now: Date = Date()) -> Date {
        Calendar.current.startOfDay(for: now)
    }

    private struct Proj {
        let name: String
        let title: String
        let agent: AgentKind
        let model: String
    }

    private static let projects: [Proj] = [
        .init(name: "orbit-api", title: "Add cursor pagination to the search endpoint",
              agent: .claudeCode, model: "claude-opus-4-8"),
        .init(name: "lantern-cli", title: "Port the argument parser and keep the old flags working",
              agent: .claudeCode, model: "claude-sonnet-5"),
        .init(name: "pixel-forge", title: "Investigate the memory leak in the worker pool",
              agent: .codex, model: "gpt-5.6-sol"),
        .init(name: "meridian-web", title: "Rebuild the settings page with the new design tokens",
              agent: .codex, model: "gpt-5.6-terra"),
        .init(name: "harbor-db", title: "Migrate the config loader from YAML to TOML",
              agent: .claudeCode, model: "claude-opus-4-8"),
        .init(name: "acme-dashboard", title: "Fix the flaky integration tests in CI",
              agent: .openCode, model: "claude-sonnet-5"),
        .init(name: "tidepool", title: "Write the release notes for 2.4",
              agent: .claudeCode, model: "claude-haiku-4-5"),
        .init(name: "signal-relay", title: "Add structured logging to the ingest path",
              agent: .codex, model: "gpt-5.3-codex"),
        .init(name: "fern-docs", title: "Generate API reference from the OpenAPI spec",
              agent: .openCode, model: "gpt-5.6-luna"),
        .init(name: "quarry", title: "Batch the vector upserts and measure the win",
              agent: .claudeCode, model: "claude-opus-4-8"),
        .init(name: "nova-shell", title: "Wire Grok Build sessions into the token dashboard",
              agent: .grok, model: "grok-4.5"),
        .init(name: "atlas-ops", title: "Refactor the deploy pipeline for multi-region rollouts",
              agent: .grok, model: "grok-4.5"),
    ]

    /// A deterministic pseudo-random source: the tour must look identical on
    /// every take, or two recordings cannot be intercut.
    private struct Rng {
        var s: UInt64
        mutating func next() -> UInt64 {
            s ^= s << 13; s ^= s >> 7; s ^= s << 17
            return s
        }
        mutating func int(_ lo: Int, _ hi: Int) -> Int {
            lo + Int(next() % UInt64(max(1, hi - lo)))
        }
        mutating func dbl(_ lo: Double, _ hi: Double) -> Double {
            lo + Double(next() % 10_000) / 10_000 * (hi - lo)
        }
    }

    private static func summary(_ p: Proj, id: String, at: Date, tokens: Int,
                                ctx: Int?, window: Int?, msgs: Int,
                                parent: String? = nil, sub: Bool = false,
                                role: String? = nil) -> SessionSummary {
        let out = tokens / 900
        let input = tokens / 22
        let read = max(0, tokens - out - input)
        return SessionSummary(
            agent: p.agent, sessionId: id, filePath: "demo://\(id)",
            projectName: p.name, cwd: "/Users/demo/code/\(p.name)",
            title: p.title, model: p.model,
            firstTimestamp: at.addingTimeInterval(-Double(msgs) * 45),
            lastTimestamp: at,
            inputTokens: input, outputTokens: out,
            cacheReadTokens: read, cacheCreationTokens: tokens / 40,
            totalTokens: tokens, messageCount: msgs,
            contextTokens: ctx, contextWindow: window,
            modelUsage: [p.model: ModelTokens(input: input, output: out,
                                              cacheRead: read, cacheWrite5m: tokens / 40)],
            recordedCostUSD: nil,
            parentSessionId: parent, isSubagent: sub, agentRole: role,
            fileSize: Int64(tokens / 3), fileMtime: at
        )
    }

    /// ~34 finished sessions spread over the last 30 days, for history and stats.
    static func sessions(now: Date = historyReferenceDate()) -> [SessionSummary] {
        var rng = Rng(s: 0x5EED_5C09_E70C_A17E)
        var out: [SessionSummary] = []
        for day in 0..<30 {
            let perDay = day < 3 ? rng.int(2, 4) : rng.int(0, 3)
            for k in 0..<perDay {
                let p = projects[rng.int(0, projects.count)]
                let at = now.addingTimeInterval(-Double(day) * 86_400 - Double(rng.int(0, 40_000)))
                let tokens = rng.int(240_000, 5_400_000)
                out.append(summary(p, id: "d\(day)-\(k)-\(p.name)", at: at,
                                   tokens: tokens,
                                   ctx: rng.int(20_000, 150_000),
                                   window: 200_000,
                                   msgs: rng.int(6, 90)))
            }
        }
        // One fan-out in history so the squad badge has something to count.
        let squad = projects[3]
        let at = now.addingTimeInterval(-5_400)
        out.append(summary(squad, id: "fanout-parent", at: at, tokens: 3_100_000,
                           ctx: 96_000, window: 258_400, msgs: 52))
        for (i, role) in ["research", "build", "verify"].enumerated() {
            out.append(summary(squad, id: "fanout-sub-\(i)", at: at, tokens: 1_900_000 + i * 240_000,
                               ctx: 70_000, window: 258_400, msgs: 30,
                               parent: "fanout-parent", sub: true, role: role))
        }
        return out.sorted { ($0.lastTimestamp ?? $0.fileMtime) > ($1.lastTimestamp ?? $1.fileMtime) }
    }

    /// Live tasks: a Codex fan-out plus three solo runs, all burning.
    static func activeTasks(now: Date = Date()) -> [ActiveTask] {
        var rng = Rng(s: 0xC0FF_EE00_D15E_A5E5)

        func task(_ s: SessionSummary, burn: Int) -> ActiveTask {
            var curve: [UsagePoint] = []
            let base = max(0, s.totalTokens - burn * 5)
            for i in 0..<9 {
                curve.append(UsagePoint(time: now.addingTimeInterval(Double(-16 + i * 2)),
                                        totalTokens: base + burn * i / 2))
            }
            curve.append(UsagePoint(time: now, totalTokens: s.totalTokens))
            return ActiveTask(
                summary: s, curve: curve,
                prediction: Prediction(p50: s.totalTokens + burn * 260,
                                       p25: s.totalTokens + burn * 90,
                                       p90: s.totalTokens + burn * 900,
                                       sampleCount: rng.int(28, 74))
            )
        }

        let squad = projects[3]   // meridian-web, Codex
        let parentId = "live-fanout"
        var out: [ActiveTask] = [
            task(summary(squad, id: parentId, at: now, tokens: 2_460_000,
                         ctx: 118_000, window: 258_400, msgs: 44), burn: 41_000)
        ]
        for (i, role) in ["research", "build", "verify"].enumerated() {
            out.append(task(summary(squad, id: "live-sub-\(i)", at: now,
                                    tokens: 1_240_000 + i * 180_000,
                                    ctx: 92_000 + i * 9_000, window: 258_400, msgs: 26,
                                    parent: parentId, sub: true, role: role),
                            burn: 22_000 + i * 6_000))
        }
        // Solo runs, including one deep into its context window so the ring
        // shows the amber/red end of its range.
        out.append(task(summary(projects[0], id: "live-orbit", at: now, tokens: 4_820_000,
                                ctx: 178_000, window: 200_000, msgs: 71), burn: 63_000))
        out.append(task(summary(projects[6], id: "live-tidepool", at: now, tokens: 640_000,
                                ctx: 41_000, window: 200_000, msgs: 12), burn: 9_000))
        out.append(task(summary(projects[8], id: "live-fern", at: now, tokens: 1_180_000,
                                ctx: 88_000, window: 200_000, msgs: 23), burn: 17_000))
        // Grok live task — shows the new agent in monitor / stats coverage.
        out.append(task(summary(projects[10], id: "live-nova", at: now, tokens: 2_180_000,
                                ctx: 142_000, window: 500_000, msgs: 38), burn: 29_000))
        return out
    }

    /// Per-task burn, so the heartbeat advances each task at its own pace rather
    /// than moving them all in lockstep — a squad whose members tick identically
    /// looks like a progress bar, not four agents.
    static func burnPerMinute(taskId: String) -> Int {
        switch taskId {
        case "live-fanout":   return 41_000
        case "live-sub-0":    return 22_000
        case "live-sub-1":    return 28_000
        case "live-sub-2":    return 34_000
        case "live-orbit":    return 63_000
        case "live-tidepool": return 9_000
        case "live-fern":     return 17_000
        case "live-nova":     return 29_000
        default:              return 12_000
        }
    }

    /// Sum of the live tasks' burns — the header's rate, and the menu bar's.
    /// One number, used by both, so the two can never contradict on screen again.
    static var totalBurnPerMinute: Int {
        ["live-fanout","live-sub-0","live-sub-1","live-sub-2",
         "live-orbit","live-tidepool","live-fern","live-nova"]
            .reduce(0) { $0 + burnPerMinute(taskId: $1) }
    }
}
