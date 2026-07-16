import Foundation

/// Parses Claude Code session transcripts:
/// ~/.claude/projects/<project-slug>/<session-uuid>.jsonl
///
/// Token usage lives on lines with type=="assistant" at message.usage.
/// Streaming can emit several lines sharing one message.id with evolving usage,
/// so usage is deduped by (message.id, requestId), keeping the last occurrence.
final class ClaudeSessionParser {
    private struct KeyedUsage {
        var model: String?
        var tokens = ModelTokens()
    }

    let filePath: String
    private(set) var offset: UInt64 = 0

    private var usageByKey: [String: KeyedUsage] = [:]
    private var sessionId: String
    private var cwd: String?
    private var gitBranch: String?
    private var model: String?
    private var summaryTitle: String?
    private var firstUserText: String?
    private var firstTimestamp: Date?
    private var lastTimestamp: Date?
    private var userMessageCount = 0
    private var lastContextTokens: Int?
    /// Peak per-message context size; used to detect large-context (1M) mode.
    private var maxContextTokens = 0

    init(filePath: String) {
        self.filePath = filePath
        self.sessionId = URL(fileURLWithPath: filePath)
            .deletingPathExtension().lastPathComponent
    }

    private static let assistantPattern = Data("\"type\":\"assistant\"".utf8)
    private static let userPattern = Data("\"type\":\"user\"".utf8)
    private static let metaPatterns = [
        Data("\"type\":\"summary\"".utf8),
        Data("\"type\":\"ai-title\"".utf8),
        Data("\"type\":\"custom-title\"".utf8),
        Data("\"type\":\"last-prompt\"".utf8),
    ]

    /// Parses any new bytes appended since the last call.
    func parseIncrement() {
        offset = JSONLReader.forEachLine(path: filePath, from: offset) { [weak self] line in
            self?.consume(line: line) ?? true
        }
    }

    @discardableResult
    private func consume(line: Data) -> Bool {
        // Cheap byte-level pre-filter: transcripts contain huge tool-result and
        // attachment lines that carry no usage; don't JSON-decode what we don't need.
        if line.range(of: Self.assistantPattern) == nil {
            let smallEnough = line.count < 1 << 16
            guard smallEnough,
                  line.range(of: Self.userPattern) != nil
                    || Self.metaPatterns.contains(where: { line.range(of: $0) != nil })
            else { return false }
        }
        guard let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
              let type = obj["type"] as? String else { return false }

        if let ts = ISO8601.parse(obj["timestamp"] as? String) {
            if firstTimestamp == nil { firstTimestamp = ts }
            lastTimestamp = ts
        }

        switch type {
        case "assistant":
            guard let message = obj["message"] as? [String: Any] else { return true }
            // "<synthetic>" marks client-injected placeholder lines with zero usage.
            guard (message["model"] as? String) != "<synthetic>" else { return true }
            if let m = message["model"] as? String { model = m }
            guard let usage = message["usage"] as? [String: Any] else { return true }
            let messageId = (message["id"] as? String) ?? (obj["uuid"] as? String) ?? UUID().uuidString
            let requestId = (obj["requestId"] as? String) ?? ""
            var t = ModelTokens()
            t.input = usage["input_tokens"] as? Int ?? 0
            t.output = usage["output_tokens"] as? Int ?? 0
            t.cacheRead = usage["cache_read_input_tokens"] as? Int ?? 0
            // Cache writes bill by TTL (5m: 1.25x, 1h: 2x). The nested breakdown
            // exists on newer transcripts; older ones only have the total —
            // attribute it to 5m (the default TTL).
            let cacheCreationTotal = usage["cache_creation_input_tokens"] as? Int ?? 0
            if let breakdown = usage["cache_creation"] as? [String: Any] {
                t.cacheWrite1h = breakdown["ephemeral_1h_input_tokens"] as? Int ?? 0
                t.cacheWrite5m = max(0, cacheCreationTotal - t.cacheWrite1h)
            } else {
                t.cacheWrite5m = cacheCreationTotal
            }
            // One API response spans several lines sharing an id; the last has final usage.
            usageByKey["\(messageId):\(requestId)"] = KeyedUsage(model: message["model"] as? String, tokens: t)
            // Context occupancy = the prompt side (input + cache read + cache
            // write). Output is generated, not part of this turn's input context.
            let ctx = t.input + t.cacheRead + cacheCreationTotal
            lastContextTokens = ctx
            maxContextTokens = max(maxContextTokens, ctx)

        case "user":
            if cwd == nil { cwd = obj["cwd"] as? String }
            if gitBranch == nil { gitBranch = obj["gitBranch"] as? String }
            if let sid = obj["sessionId"] as? String { sessionId = sid }
            guard (obj["isSidechain"] as? Bool) != true,
                  (obj["isMeta"] as? Bool) != true,
                  (obj["isCompactSummary"] as? Bool) != true,
                  obj["toolUseResult"] == nil else { return true }
            if let message = obj["message"] as? [String: Any],
               let text = Self.plainText(fromUserContent: message["content"]) {
                userMessageCount += 1
                if firstUserText == nil { firstUserText = text }
            }

        case "ai-title":
            if summaryTitle == nil, let s = obj["aiTitle"] as? String, !s.isEmpty { summaryTitle = s }

        case "custom-title":
            if let s = obj["customTitle"] as? String, !s.isEmpty { summaryTitle = s }

        case "summary": // legacy (pre-v2.1) format
            if summaryTitle == nil, let s = obj["summary"] as? String, !s.isEmpty { summaryTitle = s }

        case "last-prompt":
            if let s = obj["lastPrompt"] as? String, firstUserText == nil,
               let t = Self.plainTextCandidate(s) { firstUserText = t }

        default:
            break
        }
        return true
    }

    /// Extracts human-typed text from a user message, skipping tool results,
    /// slash-command envelopes and system-reminder attachments.
    static func plainText(fromUserContent content: Any?) -> String? {
        var text: String?
        if let s = content as? String {
            text = s
        } else if let blocks = content as? [[String: Any]] {
            for block in blocks where (block["type"] as? String) == "text" {
                if let t = block["text"] as? String { text = t; break }
            }
        }
        return plainTextCandidate(text)
    }

    static func plainTextCandidate(_ text: String?) -> String? {
        guard var t = text?.trimmingCharacters(in: .whitespacesAndNewlines),
              !t.isEmpty else { return nil }
        if t.hasPrefix("<") { return nil } // <command-name>, <system-reminder>, <local-command-stdout>…
        if t.hasPrefix("Caveat:") { return nil }
        t = t.replacingOccurrences(of: "\n", with: " ")
        return String(t.prefix(200))
    }

    func summary(fileSize: Int64, fileMtime: Date) -> SessionSummary {
        var byModel: [String: ModelTokens] = [:]
        for u in usageByKey.values {
            let key = u.model ?? "unknown"
            byModel[key] = (byModel[key] ?? ModelTokens()) + u.tokens
        }
        let total = byModel.values.reduce(ModelTokens(), +)
        let cacheCreation = total.cacheWrite5m + total.cacheWrite1h
        let project = cwd.map { URL(fileURLWithPath: $0).lastPathComponent }
            ?? Self.projectName(fromSlugDirectory: filePath)
        let title = summaryTitle ?? firstUserText ?? "(无标题会话)"
        return SessionSummary(
            agent: .claudeCode,
            sessionId: sessionId,
            filePath: filePath,
            projectName: project,
            cwd: cwd,
            title: title,
            model: model,
            firstTimestamp: firstTimestamp,
            lastTimestamp: lastTimestamp,
            inputTokens: total.input,
            outputTokens: total.output,
            cacheReadTokens: total.cacheRead,
            cacheCreationTokens: cacheCreation,
            totalTokens: total.input + total.output + total.cacheRead + cacheCreation,
            messageCount: userMessageCount + usageByKey.count,
            contextTokens: lastContextTokens,
            // Self-correcting window: a session whose context ever exceeded 200K
            // (or an explicit [1m] model) is running in 1M-context mode; Haiku
            // and normal sessions stay at 200K.
            contextWindow: (model?.contains("[1m]") == true || maxContextTokens > 200_000)
                ? 1_000_000 : 200_000,
            modelUsage: byModel,
            recordedCostUSD: nil,
            fileSize: fileSize,
            fileMtime: fileMtime
        )
    }

    private static func projectName(fromSlugDirectory filePath: String) -> String {
        let slug = URL(fileURLWithPath: filePath).deletingLastPathComponent().lastPathComponent
        // "-Users-alice-my-project" -> "project" (the slug's last dash segment)
        let parts = slug.split(separator: "-").filter { !$0.isEmpty }
        return parts.last.map(String.init) ?? slug
    }
}
