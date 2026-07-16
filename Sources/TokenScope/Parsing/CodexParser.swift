import Foundation

/// Parses Codex CLI/Desktop rollout files:
/// ~/.codex/sessions/YYYY/MM/DD/rollout-<timestamp>-<uuid>.jsonl
///
/// Token usage arrives as event_msg lines with payload.type == "token_count":
/// payload.info.total_token_usage is cumulative (monotonic, survives compaction)
/// and payload.info.last_token_usage is the latest API call's delta.
///
/// Two counting hazards, both verified against this machine's corpus:
/// - Resumed/forked/subagent rollouts INHERIT the parent's cumulative total, so a
///   file's own usage is (last_total - first_total + first_event_last), not last_total.
/// - Consecutive token_count events may repeat an identical total, so summing
///   last_token_usage overcounts; deltas must come from diffing cumulative totals.
final class CodexSessionParser {
    private struct Cumulative {
        var input = 0
        var cached = 0
        var output = 0
        var total = 0

        init() {}
        init(input: Int, cached: Int, output: Int, total: Int) {
            self.input = input
            self.cached = cached
            self.output = output
            self.total = total
        }
        init(_ usage: [String: Any]) {
            input = usage["input_tokens"] as? Int ?? 0
            cached = usage["cached_input_tokens"] as? Int ?? 0
            output = usage["output_tokens"] as? Int ?? 0
            total = usage["total_tokens"] as? Int ?? 0
        }
    }
    let filePath: String
    private(set) var offset: UInt64 = 0

    private var sessionId: String
    private var cwd: String?
    private var model: String?
    private var source: String?
    private var firstUserText: String?
    private var firstTimestamp: Date?
    private var lastTimestamp: Date?
    private var userMessageCount = 0
    private var agentMessageCount = 0

    private var prevCumulative: Cumulative?
    /// Own usage per model, accumulated from cumulative-counter deltas.
    /// Delta-based accumulation strips fork/resume carryover (the inherited
    /// starting total never enters any delta) and dedupes repeat emissions
    /// (identical totals produce a zero delta).
    private var usageByModel: [String: ModelTokens] = [:]
    private var lastContextTokens: Int?
    private var contextWindow: Int?
    private var sawSessionMeta = false
    private var parentSessionId: String?
    private var isSubagent = false
    private var agentRole: String?

    init(filePath: String) {
        self.filePath = filePath
        // rollout-2026-07-15T04-17-51-<uuid>.jsonl -> <uuid>
        let stem = URL(fileURLWithPath: filePath).deletingPathExtension().lastPathComponent
        let comps = stem.components(separatedBy: "-")
        self.sessionId = comps.count > 5 ? comps.suffix(5).joined(separator: "-") : stem
    }

    private static let interestingPatterns = [
        Data("\"type\":\"session_meta\"".utf8),
        Data("\"type\":\"turn_context\"".utf8),
        Data("\"type\":\"token_count\"".utf8),
        Data("\"type\":\"user_message\"".utf8),
        Data("\"type\":\"agent_message\"".utf8),
    ]
    private static let responseItemPattern = Data("\"type\":\"response_item\"".utf8)

    func parseIncrement() {
        offset = JSONLReader.forEachLine(path: filePath, from: offset) { [weak self] line in
            self?.consume(line: line) ?? true
        }
    }

    @discardableResult
    private func consume(line: Data) -> Bool {
        // Rollout files reach tens of MB; most bytes sit in response_item payloads
        // we don't need. Byte-level pre-filter before JSON decoding.
        if !Self.interestingPatterns.contains(where: { line.range(of: $0) != nil }) {
            // response_item user messages are only needed as a title fallback.
            guard firstUserText == nil, line.count < 1 << 15,
                  line.range(of: Self.responseItemPattern) != nil else { return false }
        }
        guard let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
              let type = obj["type"] as? String else { return false }

        if let ts = ISO8601.parse(obj["timestamp"] as? String) {
            if firstTimestamp == nil { firstTimestamp = ts }
            lastTimestamp = ts
        }

        guard let payload = obj["payload"] as? [String: Any] else { return true }

        switch type {
        case "session_meta":
            // Only the FIRST session_meta identifies this file: metas are re-appended
            // on resume, and subagent rollouts embed the PARENT's meta as line 2.
            guard !sawSessionMeta else { return true }
            sawSessionMeta = true
            cwd = payload["cwd"] as? String ?? cwd
            source = payload["source"] as? String ?? source
            if let id = payload["id"] as? String { sessionId = id }
            if let m = payload["model"] as? String { model = m }
            if let w = payload["context_window"] as? Int { contextWindow = w }
            // Fan-out linkage: a forked/subagent rollout points back to its parent.
            parentSessionId = payload["forked_from_id"] as? String
                ?? payload["parent_thread_id"] as? String
            // source is a string ("vscode") on normal sessions, an object with
            // a "subagent" block on spawned subagents.
            if let src = payload["source"] as? [String: Any],
               let sub = src["subagent"] as? [String: Any] {
                isSubagent = true
                if let spawn = sub["thread_spawn"] as? [String: Any] {
                    parentSessionId = parentSessionId ?? spawn["parent_thread_id"] as? String
                    agentRole = (spawn["agent_role"] as? String)
                        ?? (spawn["agent_nickname"] as? String)
                }
            }

        case "turn_context":
            if let m = payload["model"] as? String { model = m }
            if let c = payload["cwd"] as? String { cwd = c }

        case "event_msg":
            consumeEvent(payload: payload)

        case "response_item":
            // Older rollouts carry the conversation here; count user messages for stats.
            if (payload["type"] as? String) == "message",
               (payload["role"] as? String) == "user",
               firstUserText == nil,
               let content = payload["content"] as? [[String: Any]] {
                for block in content where (block["type"] as? String) == "input_text" {
                    if let t = Self.cleanUserText(block["text"] as? String) {
                        firstUserText = t
                        break
                    }
                }
            }

        default:
            break
        }
        return true
    }

    private func consumeEvent(payload: [String: Any]) {
        switch payload["type"] as? String {
        case "user_message":
            userMessageCount += 1
            if firstUserText == nil,
               let t = Self.cleanUserText(payload["message"] as? String) {
                firstUserText = t
            }

        case "agent_message":
            agentMessageCount += 1

        case "token_count":
            guard let info = payload["info"] as? [String: Any] else { return }
            if let w = info["model_context_window"] as? Int { contextWindow = w }
            if let last = info["last_token_usage"] as? [String: Any] {
                let input = last["input_tokens"] as? Int ?? 0
                let output = last["output_tokens"] as? Int ?? 0
                if input > 0 { lastContextTokens = input + output }
            }
            if let total = info["total_token_usage"] as? [String: Any] {
                let cum = Cumulative(total)
                // First event of a resumed/forked file: the inherited cumulative
                // total is not ours — only that event's own call (last_token_usage) is.
                let delta: Cumulative
                if let prev = prevCumulative {
                    delta = Cumulative(
                        input: max(0, cum.input - prev.input),
                        cached: max(0, cum.cached - prev.cached),
                        output: max(0, cum.output - prev.output),
                        total: max(0, cum.total - prev.total)
                    )
                } else if let last = info["last_token_usage"] as? [String: Any] {
                    delta = Cumulative(last)
                } else {
                    delta = Cumulative()
                }
                prevCumulative = cum

                if delta.total > 0 {
                    let key = model ?? "unknown"
                    var t = usageByModel[key] ?? ModelTokens()
                    t.input += max(0, delta.input - delta.cached)
                    t.cacheRead += delta.cached
                    t.output += delta.output
                    usageByModel[key] = t
                }
            }

        default:
            break
        }
    }

    static func cleanUserText(_ raw: String?) -> String? {
        guard var t = raw?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        // Skip synthetic envelopes Codex injects as user messages.
        if t.hasPrefix("<") { return nil } // <user_instructions>, <environment_context>, <turn_aborted>…
        if t.hasPrefix("#") && t.contains("AGENTS.md") { return nil }
        if t.hasPrefix("# Files mentioned") || t.hasPrefix("## My request for Codex") { return nil }
        t = t.replacingOccurrences(of: "\n", with: " ")
        return String(t.prefix(200))
    }

    func summary(fileSize: Int64, fileMtime: Date) -> SessionSummary {
        let total = usageByModel.values.reduce(ModelTokens(), +)
        let project = cwd.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "Codex"
        return SessionSummary(
            agent: .codex,
            sessionId: sessionId,
            filePath: filePath,
            projectName: project,
            cwd: cwd,
            title: firstUserText ?? "(无标题会话)",
            model: model,
            firstTimestamp: firstTimestamp,
            lastTimestamp: lastTimestamp,
            inputTokens: total.input,
            outputTokens: total.output,
            cacheReadTokens: total.cacheRead,
            cacheCreationTokens: 0,
            totalTokens: total.input + total.output + total.cacheRead,
            messageCount: userMessageCount + agentMessageCount,
            contextTokens: lastContextTokens,
            contextWindow: contextWindow,
            modelUsage: usageByModel,
            recordedCostUSD: nil,
            parentSessionId: parentSessionId,
            isSubagent: isSubagent,
            agentRole: agentRole,
            fileSize: fileSize,
            fileMtime: fileMtime
        )
    }
}
