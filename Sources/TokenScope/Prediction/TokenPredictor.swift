import Foundation

/// Predicts a running task's final token consumption from the empirical
/// distribution of past sessions.
///
/// Model: given the tokens consumed so far `c`, look at historical sessions of
/// the same agent (preferring the same project when there is enough data) whose
/// final total reached at least `c`, and report the p25/p50/p90 of those finals.
/// This is a conditional survival estimate — simple, robust to outliers, and it
/// gets sharper as the task progresses.
struct TokenPredictor {
    private var finalsByAgent: [AgentKind: [Int]] = [:]
    private var finalsByAgentProject: [String: [Int]] = [:]

    /// Historical sessions worth learning from: non-trivial and recent.
    init(historical: [SessionSummary], now: Date = Date(), maxAge: TimeInterval = 120 * 86400) {
        for s in historical {
            guard s.totalTokens >= 2_000 else { continue }
            if let last = s.lastTimestamp, now.timeIntervalSince(last) > maxAge { continue }
            finalsByAgent[s.agent, default: []].append(s.totalTokens)
            finalsByAgentProject["\(s.agent.rawValue)|\(s.projectName)", default: []].append(s.totalTokens)
        }
        for k in finalsByAgent.keys { finalsByAgent[k]?.sort() }
        for k in finalsByAgentProject.keys { finalsByAgentProject[k]?.sort() }
    }

    func predict(for session: SessionSummary) -> Prediction? {
        let current = session.totalTokens
        let projectKey = "\(session.agent.rawValue)|\(session.projectName)"

        // Prefer project-specific history when it is substantial.
        var pool = finalsByAgentProject[projectKey] ?? []
        if pool.count < 15 { pool = finalsByAgent[session.agent] ?? [] }
        guard !pool.isEmpty else { return nil }

        let conditional = suffix(of: pool, atLeast: current)
        if conditional.count >= 5 {
            return Prediction(
                p50: max(current, quantile(conditional, 0.5)),
                p25: max(current, quantile(conditional, 0.25)),
                p90: max(current, quantile(conditional, 0.9)),
                sampleCount: conditional.count
            )
        }

        // Task already beyond nearly all history: extrapolate mildly past the max.
        let observedMax = pool[pool.count - 1]
        let p50 = max(current, Int(Double(max(current, observedMax)) * 1.1))
        return Prediction(
            p50: p50,
            p25: current,
            p90: Int(Double(p50) * 1.4),
            sampleCount: conditional.count
        )
    }

    /// Elements of a sorted array >= threshold (binary search).
    private func suffix(of sorted: [Int], atLeast threshold: Int) -> ArraySlice<Int> {
        var lo = 0, hi = sorted.count
        while lo < hi {
            let mid = (lo + hi) / 2
            if sorted[mid] < threshold { lo = mid + 1 } else { hi = mid }
        }
        return sorted[lo...]
    }

    private func quantile(_ slice: ArraySlice<Int>, _ q: Double) -> Int {
        let arr = Array(slice)
        guard !arr.isEmpty else { return 0 }
        let idx = min(arr.count - 1, Int(Double(arr.count - 1) * q + 0.5))
        return arr[idx]
    }
}
