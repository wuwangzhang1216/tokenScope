import Foundation

enum AgentKind: String, Codable, CaseIterable, Identifiable {
    case claudeCode = "claude"
    case codex = "codex"
    case openCode = "opencode"
    case grok = "grok"

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claudeCode: return "Claude Code"
        case .codex: return "Codex"
        case .openCode: return "opencode"
        case .grok: return "Grok"
        }
    }
}

/// Per-model token buckets within one session. Models change mid-session
/// (Claude Code switches between Opus/Fable/Haiku), so cost must be attributed
/// at message level, never per-session.
struct ModelTokens: Codable, Equatable {
    /// Uncached input tokens.
    var input = 0
    var output = 0
    /// Cached input read back (Anthropic cache_read / OpenAI cached input).
    var cacheRead = 0
    /// Anthropic cache writes by TTL (billed 1.25x / 2x input). OpenAI has no
    /// write charge — always 0 for codex.
    var cacheWrite5m = 0
    var cacheWrite1h = 0

    static func + (l: ModelTokens, r: ModelTokens) -> ModelTokens {
        ModelTokens(
            input: l.input + r.input,
            output: l.output + r.output,
            cacheRead: l.cacheRead + r.cacheRead,
            cacheWrite5m: l.cacheWrite5m + r.cacheWrite5m,
            cacheWrite1h: l.cacheWrite1h + r.cacheWrite1h
        )
    }
}

/// Aggregated per-session summary, cheap to keep in memory for every session on disk.
struct SessionSummary: Identifiable, Codable, Equatable {
    var id: String { filePath }

    let agent: AgentKind
    let sessionId: String
    let filePath: String
    var projectName: String
    var cwd: String?
    var title: String
    var model: String?

    var firstTimestamp: Date?
    var lastTimestamp: Date?

    var inputTokens: Int
    var outputTokens: Int
    var cacheReadTokens: Int
    var cacheCreationTokens: Int
    /// Canonical per-agent total used for ranking, stats and prediction.
    var totalTokens: Int
    var messageCount: Int
    /// Latest known context-window usage (codex: tokens in context / window size).
    var contextTokens: Int?
    var contextWindow: Int?

    /// Message-level token attribution per model id (for cost computation).
    /// nil on cache entries written before cost support.
    var modelUsage: [String: ModelTokens]?
    /// Authoritative cost when the source records it itself (opencode's DB);
    /// nil means "compute from modelUsage × pricing table".
    var recordedCostUSD: Double?

    /// Codex fan-out linkage: a subagent rollout's parent thread id, from the
    /// first session_meta (forked_from_id / parent_thread_id). nil on parents
    /// and standalone sessions.
    var parentSessionId: String?
    /// This rollout is a Codex subagent (source.subagent present).
    var isSubagent: Bool = false
    /// Subagent role/nickname if Codex records one (source.subagent.thread_spawn).
    var agentRole: String?

    var fileSize: Int64
    var fileMtime: Date

    var duration: TimeInterval? {
        guard let f = firstTimestamp, let l = lastTimestamp, l > f else { return nil }
        return l.timeIntervalSince(f)
    }
}

/// A point on a session's cumulative-consumption curve (kept only for active sessions).
struct UsagePoint: Codable, Equatable {
    let time: Date
    let totalTokens: Int
}

/// A currently-running task: summary + live curve + prediction.
struct ActiveTask: Identifiable, Equatable {
    var id: String { summary.filePath }
    var summary: SessionSummary
    var curve: [UsagePoint]
    var prediction: Prediction?

    /// Tokens per minute over the recent window. The first curve point is the
    /// backfilled historical total at attach time, not live consumption — skip it.
    var burnRate: Double? {
        let live = curve.dropFirst()
        guard live.count >= 2 else { return nil }
        let recent = live.suffix(12)
        guard let first = recent.first, let last = recent.last,
              last.time > first.time else { return nil }
        // Curve points only append while tokens grow, so a stalled session
        // keeps its last burst forever — a rate is only real while fresh.
        guard Date().timeIntervalSince(last.time) < UsageStore.activeWindow else { return nil }
        let dt = last.time.timeIntervalSince(first.time) / 60.0
        guard dt > 0.05 else { return nil }
        return Double(last.totalTokens - first.totalTokens) / dt
    }
}

struct Prediction: Equatable {
    /// Median predicted final total for this task.
    let p50: Int
    /// Optimistic (25th percentile) final total.
    let p25: Int
    /// Pessimistic (90th percentile) final total.
    let p90: Int
    /// Number of historical sessions the estimate is based on.
    let sampleCount: Int
}

/// One day of aggregated usage for the stats charts.
struct DailyUsage: Identifiable, Equatable {
    var id: String { "\(day.timeIntervalSince1970)-\(agent.rawValue)" }
    let day: Date
    let agent: AgentKind
    var totalTokens: Int
    var outputTokens: Int
    var sessionCount: Int
}

extension Int {
    /// 1234 -> "1.2K", 1234567 -> "1.2M". Thresholds sit at each format's
    /// rounding boundary so 999_600 renders "1.00M", never "1000K".
    var tokenAbbreviated: String {
        let n = Double(self)
        switch abs(n) {
        case 999_995_000_000...: return String(format: "%.2fT", n / 1_000_000_000_000)
        case 999_995_000...: return String(format: "%.2fB", n / 1_000_000_000)
        case 999_500...: return String(format: "%.2fM", n / 1_000_000)
        case 9_950...: return String(format: "%.0fK", n / 1_000)
        case 999.5...: return String(format: "%.1fK", n / 1_000)
        default: return "\(self)"
        }
    }
}

extension TimeInterval {
    var compactDuration: String {
        let s = Int(self)
        if s < 60 { return "\(s)s" }
        if s < 3600 { return "\(s / 60)m\(s % 60 == 0 ? "" : " \(s % 60)s")" }
        let h = s / 3600
        let m = (s % 3600) / 60
        return m == 0 ? "\(h)h" : "\(h)h \(m)m"
    }
}
