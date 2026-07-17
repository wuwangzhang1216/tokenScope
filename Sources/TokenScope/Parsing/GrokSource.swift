import Foundation

/// Reads Grok Build / Grok CLI sessions under ~/.grok/sessions.
///
/// Layout (see ~/.grok/docs/user-guide/17-sessions.md):
///   ~/.grok/sessions/<url-encoded-cwd>/<session-id>/
///     summary.json       — title, model, timestamps, message counts
///     updates.jsonl      — ACP stream; `turn_completed.usage` is durable billed usage
///     chat_history.jsonl — conversation for the viewer
///     signals.json       — context occupancy (written after turns settle)
///
/// Mid-turn Grok only exposes context size via `_meta.totalTokens`. Per-call
/// breakdown (`prompt_tokens` / `cached_prompt_tokens` / `completion_tokens`)
/// also lands in ~/.grok/logs/unified.jsonl as `shell.turn.inference_done` —
/// used to keep live totals accurate until the next `turn_completed`.
///
/// Usage fields on turn_completed:
///   inputTokens        = uncached + cache-read (full prompt side)
///   cachedReadTokens   = cache hits
///   outputTokens       = completion (includes reasoning)
///   totalTokens        = inputTokens + outputTokens
enum GrokSource {
    static let rootDir = NSString(string: "~/.grok").expandingTildeInPath
    static let sessionsRoot = rootDir + "/sessions"
    static let activeSessionsPath = rootDir + "/active_sessions.json"
    static let unifiedLogPath = rootDir + "/logs/unified.jsonl"
    static let pathPrefix = "grok://"

    static var sessionsExist: Bool {
        FileManager.default.fileExists(atPath: sessionsRoot)
    }

    /// Change signature over session trees + unified log so the store can skip
    /// work when nothing moved.
    static func changeSignature() -> String {
        let fm = FileManager.default
        var sig = ""
        for p in [sessionsRoot, unifiedLogPath, activeSessionsPath] {
            if let attrs = try? fm.attributesOfItem(atPath: p),
               let size = attrs[.size] as? Int64,
               let mtime = attrs[.modificationDate] as? Date {
                sig += "\(size):\(mtime.timeIntervalSince1970);"
            }
        }
        // Session dirs update independently of the root dir mtime on some FS.
        guard let en = fm.enumerator(atPath: sessionsRoot) else { return sig }
        var n = 0
        for case let rel as String in en {
            let base = (rel as NSString).lastPathComponent
            guard base == "summary.json" || base == "updates.jsonl" || base == "signals.json"
            else { continue }
            let path = "\(sessionsRoot)/\(rel)"
            if let attrs = try? fm.attributesOfItem(atPath: path),
               let size = attrs[.size] as? Int64,
               let mtime = attrs[.modificationDate] as? Date {
                sig += "\(size):\(mtime.timeIntervalSince1970);"
                n += 1
                // Cap: signature only needs to detect change, not enumerate forever.
                if n > 4_000 { break }
            }
        }
        return sig
    }

    // MARK: - Summaries

    static func loadSummaries() -> [String: SessionSummary] {
        let fm = FileManager.default
        guard fm.fileExists(atPath: sessionsRoot) else { return [:] }

        let liveUsage = loadUnifiedUsage()
        var result: [String: SessionSummary] = [:]

        guard let projects = try? fm.contentsOfDirectory(atPath: sessionsRoot) else { return [:] }
        for project in projects {
            let projectPath = "\(sessionsRoot)/\(project)"
            var isDir: ObjCBool = false
            guard fm.fileExists(atPath: projectPath, isDirectory: &isDir), isDir.boolValue else { continue }
            // Project dir name is URL-encoded cwd (or slug+hash).
            guard let sessions = try? fm.contentsOfDirectory(atPath: projectPath) else { continue }
            for sid in sessions {
                let sessionDir = "\(projectPath)/\(sid)"
                guard fm.fileExists(atPath: sessionDir, isDirectory: &isDir), isDir.boolValue else { continue }
                let summaryPath = "\(sessionDir)/summary.json"
                guard fm.fileExists(atPath: summaryPath),
                      let summary = loadSession(
                        sessionDir: sessionDir,
                        sessionId: sid,
                        projectSlug: project,
                        liveUsage: liveUsage[sid]
                      )
                else { continue }
                result[summary.filePath] = summary
            }
        }
        return result
    }

    private static func loadSession(
        sessionDir: String,
        sessionId: String,
        projectSlug: String,
        liveUsage: ModelTokens?
    ) -> SessionSummary? {
        let summaryPath = "\(sessionDir)/summary.json"
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: summaryPath)),
              let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else { return nil }

        let info = obj["info"] as? [String: Any]
        let cwd = (info?["cwd"] as? String) ?? decodeCwd(fromProjectSlug: projectSlug)
        let sessionIdResolved = (info?["id"] as? String) ?? sessionId
        let title = (obj["generated_title"] as? String)
            ?? (obj["session_summary"] as? String)
            ?? "(无标题会话)"
        let model = obj["current_model_id"] as? String
        let firstTs = ISO8601.parse(obj["created_at"] as? String)
        let lastTs = ISO8601.parse(obj["last_active_at"] as? String)
            ?? ISO8601.parse(obj["updated_at"] as? String)
        let numMessages = obj["num_messages"] as? Int ?? 0
        let numChat = obj["num_chat_messages"] as? Int ?? 0

        let updatesPath = "\(sessionDir)/updates.jsonl"
        let parsed = parseUpdates(path: updatesPath)
        let signals = loadSignals(sessionDir: sessionDir)

        // Prefer durable turn_completed; lift with live unified log while a turn
        // is still open (no turn_completed yet for the current turn).
        var byModel = parsed.modelUsage
        var input = parsed.input
        var output = parsed.output
        var cacheRead = parsed.cacheRead
        if let live = liveUsage {
            let liveTotal = live.input + live.output + live.cacheRead
            let durableTotal = input + output + cacheRead
            if liveTotal > durableTotal {
                // Live log is the running total for this process lifetime.
                // Attribute whole-session lift to the known model id.
                let key = model ?? "unknown"
                byModel = [key: live]
                input = live.input
                output = live.output
                cacheRead = live.cacheRead
            }
        }

        let contextTokens = parsed.lastContextTokens
            ?? signals?.contextTokensUsed
        let contextWindow = signals?.contextWindowTokens ?? 500_000

        // If we still have no billed usage (crash before turn_completed, log
        // rotated), surface context occupancy so the session is not invisible.
        var total = input + output + cacheRead
        if total == 0, let ctx = contextTokens, ctx > 0 {
            total = ctx
            input = ctx
            let key = model ?? "unknown"
            byModel = [key: ModelTokens(input: ctx, output: 0, cacheRead: 0)]
        }

        let fm = FileManager.default
        let mtime: Date = {
            if let attrs = try? fm.attributesOfItem(atPath: updatesPath),
               let m = attrs[.modificationDate] as? Date { return m }
            if let attrs = try? fm.attributesOfItem(atPath: summaryPath),
               let m = attrs[.modificationDate] as? Date { return m }
            return lastTs ?? Date()
        }()
        let fileSize: Int64 = {
            let u = (try? fm.attributesOfItem(atPath: updatesPath))?[.size] as? Int64 ?? 0
            let s = (try? fm.attributesOfItem(atPath: summaryPath))?[.size] as? Int64 ?? 0
            return u + s
        }()

        let projectName = cwd.map { URL(fileURLWithPath: $0).lastPathComponent }
            ?? decodeProjectName(fromProjectSlug: projectSlug)

        return SessionSummary(
            agent: .grok,
            sessionId: sessionIdResolved,
            filePath: pathPrefix + sessionIdResolved,
            projectName: projectName,
            cwd: cwd,
            title: title,
            model: model,
            firstTimestamp: firstTs,
            lastTimestamp: lastTs ?? mtime,
            inputTokens: input,
            outputTokens: output,
            cacheReadTokens: cacheRead,
            cacheCreationTokens: 0,
            totalTokens: total,
            messageCount: max(numMessages, numChat, parsed.userMessageCount + parsed.assistantChunks),
            contextTokens: contextTokens,
            contextWindow: contextWindow,
            modelUsage: byModel.isEmpty ? nil : byModel,
            recordedCostUSD: nil,
            fileSize: fileSize,
            fileMtime: mtime
        )
    }

    // MARK: - updates.jsonl

    private struct UpdatesParse {
        var input = 0
        var output = 0
        var cacheRead = 0
        var modelUsage: [String: ModelTokens] = [:]
        var lastContextTokens: Int?
        var userMessageCount = 0
        var assistantChunks = 0
    }

    private static func parseUpdates(path: String) -> UpdatesParse {
        var r = UpdatesParse()
        guard FileManager.default.fileExists(atPath: path) else { return r }

        let turnCompleted = Data("\"sessionUpdate\":\"turn_completed\"".utf8)
        let totalTokensKey = Data("\"totalTokens\":".utf8)
        let userChunk = Data("\"sessionUpdate\":\"user_message_chunk\"".utf8)
        let agentChunk = Data("\"sessionUpdate\":\"agent_message_chunk\"".utf8)

        JSONLReader.forEachLine(path: path) { line in
            // Cheap pre-filter: most lines are tool_call noise.
            let interesting = line.range(of: turnCompleted) != nil
                || line.range(of: totalTokensKey) != nil
                || line.range(of: userChunk) != nil
                || line.range(of: agentChunk) != nil
            guard interesting else { return false }

            guard let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
                  let params = obj["params"] as? [String: Any]
            else { return true }

            if let meta = params["_meta"] as? [String: Any],
               let t = intValue(meta["totalTokens"]) {
                r.lastContextTokens = t
            }

            guard let update = params["update"] as? [String: Any],
                  let kind = update["sessionUpdate"] as? String
            else { return true }

            switch kind {
            case "turn_completed":
                if let usage = update["usage"] as? [String: Any] {
                    applyUsage(usage, into: &r)
                }
            case "user_message_chunk":
                r.userMessageCount += 1
            case "agent_message_chunk":
                r.assistantChunks += 1
            default:
                break
            }
            return true
        }
        return r
    }

    /// Accumulates one turn_completed.usage block into the running session totals.
    private static func applyUsage(_ usage: [String: Any], into r: inout UpdatesParse) {
        if let byModel = usage["modelUsage"] as? [String: Any], !byModel.isEmpty {
            for (model, raw) in byModel {
                guard let u = raw as? [String: Any] else { continue }
                let tokens = tokensFromUsage(u)
                r.modelUsage[model] = (r.modelUsage[model] ?? ModelTokens()) + tokens
                r.input += tokens.input
                r.output += tokens.output
                r.cacheRead += tokens.cacheRead
            }
            return
        }
        let tokens = tokensFromUsage(usage)
        let key = "unknown"
        r.modelUsage[key] = (r.modelUsage[key] ?? ModelTokens()) + tokens
        r.input += tokens.input
        r.output += tokens.output
        r.cacheRead += tokens.cacheRead
    }

    /// turn_completed reports inputTokens as (uncached + cache-read).
    private static func tokensFromUsage(_ u: [String: Any]) -> ModelTokens {
        let inputAll = intValue(u["inputTokens"]) ?? 0
        let cached = intValue(u["cachedReadTokens"]) ?? 0
        let output = intValue(u["outputTokens"]) ?? 0
        return ModelTokens(
            input: max(0, inputAll - cached),
            output: output,
            cacheRead: cached,
            cacheWrite5m: 0,
            cacheWrite1h: 0
        )
    }

    // MARK: - signals.json

    private struct Signals {
        var contextTokensUsed: Int?
        var contextWindowTokens: Int?
    }

    private static func loadSignals(sessionDir: String) -> Signals? {
        let path = "\(sessionDir)/signals.json"
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: path)),
              let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
        else { return nil }
        return Signals(
            contextTokensUsed: intValue(obj["contextTokensUsed"]),
            contextWindowTokens: intValue(obj["contextWindowTokens"])
        )
    }

    // MARK: - unified.jsonl (live per-call usage)

    /// sid -> aggregated ModelTokens from shell.turn.inference_done lines.
    private static func loadUnifiedUsage() -> [String: ModelTokens] {
        var bySid: [String: ModelTokens] = [:]
        guard FileManager.default.fileExists(atPath: unifiedLogPath) else { return bySid }

        let marker = Data("shell.turn.inference_done".utf8)
        JSONLReader.forEachLine(path: unifiedLogPath) { line in
            guard line.range(of: marker) != nil else { return false }
            guard let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
                  (obj["msg"] as? String) == "shell.turn.inference_done",
                  let sid = obj["sid"] as? String,
                  let ctx = obj["ctx"] as? [String: Any]
            else { return true }

            let prompt = intValue(ctx["prompt_tokens"]) ?? 0
            let cached = intValue(ctx["cached_prompt_tokens"]) ?? 0
            let completion = intValue(ctx["completion_tokens"]) ?? 0
            let delta = ModelTokens(
                input: max(0, prompt - cached),
                output: completion,
                cacheRead: cached
            )
            bySid[sid] = (bySid[sid] ?? ModelTokens()) + delta
            return true
        }
        return bySid
    }

    // MARK: - Live PIDs

    /// Session ids of Grok processes that are still alive (from active_sessions.json).
    static func liveSessionIds() -> Set<String> {
        var ids: Set<String> = []
        guard let data = try? Data(contentsOf: URL(fileURLWithPath: activeSessionsPath)),
              let arr = (try? JSONSerialization.jsonObject(with: data)) as? [[String: Any]]
        else { return ids }
        for obj in arr {
            guard let sid = obj["session_id"] as? String else { continue }
            if let pid = obj["pid"] as? Int32, kill(pid, 0) == 0 {
                ids.insert(sid)
            } else if let pidNum = obj["pid"] as? Int, kill(Int32(pidNum), 0) == 0 {
                ids.insert(sid)
            }
        }
        return ids
    }

    // MARK: - Conversation

    static func loadConversation(sessionID: String) -> [ChatMessage] {
        guard let dir = findSessionDir(sessionID: sessionID) else { return [] }
        let path = "\(dir)/chat_history.jsonl"
        var messages: [ChatMessage] = []
        var nextId = 0
        JSONLReader.forEachLine(
            path: path,
            shouldStop: { messages.count >= ConversationLoader.maxMessages }
        ) { line in
            guard messages.count < ConversationLoader.maxMessages,
                  line.count < ConversationLoader.maxLineBytes,
                  let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
                  let type = obj["type"] as? String
            else { return true }

            switch type {
            case "user":
                if let t = userFacingText(obj["content"]) {
                    messages.append(ChatMessage(id: nextId, role: .user, text: t, timestamp: nil))
                    nextId += 1
                }
            case "assistant":
                if let t = plainText(obj["content"]) {
                    messages.append(ChatMessage(id: nextId, role: .assistant, text: t, timestamp: nil))
                    nextId += 1
                }
                if let calls = obj["tool_calls"] as? [[String: Any]] {
                    for call in calls {
                        if let name = call["name"] as? String {
                            messages.append(ChatMessage(id: nextId, role: .tool, text: name, timestamp: nil))
                            nextId += 1
                        }
                    }
                }
            case "tool_result":
                // Skip bulky tool payloads; the call name is already recorded.
                break
            case "reasoning", "system":
                break
            default:
                break
            }
            return true
        }
        return messages
    }

    private static func findSessionDir(sessionID: String) -> String? {
        let fm = FileManager.default
        guard let en = fm.enumerator(atPath: sessionsRoot) else { return nil }
        for case let rel as String in en {
            if (rel as NSString).lastPathComponent == sessionID {
                let path = "\(sessionsRoot)/\(rel)"
                var isDir: ObjCBool = false
                if fm.fileExists(atPath: path, isDirectory: &isDir), isDir.boolValue {
                    return path
                }
            }
        }
        return nil
    }

    private static func plainText(_ content: Any?) -> String? {
        if let s = content as? String {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            return t.isEmpty ? nil : String(t.prefix(4_000))
        }
        if let blocks = content as? [[String: Any]] {
            var parts: [String] = []
            for block in blocks {
                if let t = block["text"] as? String {
                    let trimmed = t.trimmingCharacters(in: .whitespacesAndNewlines)
                    if !trimmed.isEmpty { parts.append(trimmed) }
                }
            }
            if parts.isEmpty { return nil }
            return String(parts.joined(separator: "\n").prefix(4_000))
        }
        return nil
    }

    /// Pulls the human-typed query out of Grok's chat_history envelopes
    /// (`<user_query>…</user_query>`), skipping system-reminder / user_info
    /// injection blocks that also arrive as type=="user".
    private static func userFacingText(_ content: Any?) -> String? {
        guard let raw = plainText(content) else { return nil }
        if let range = raw.range(of: "<user_query>"),
           let end = raw.range(of: "</user_query>") {
            let inner = raw[range.upperBound..<end.lowerBound]
                .trimmingCharacters(in: .whitespacesAndNewlines)
            return inner.isEmpty ? nil : String(inner.prefix(4_000))
        }
        // Skip injected envelopes.
        if raw.hasPrefix("<user_info>") || raw.hasPrefix("<system-reminder>")
            || raw.hasPrefix("<system-") || raw.contains("<system-reminder>") {
            return nil
        }
        if raw.hasPrefix("<") { return nil }
        return raw
    }

    // MARK: - Helpers

    private static func intValue(_ any: Any?) -> Int? {
        if let i = any as? Int { return i }
        if let n = any as? NSNumber { return n.intValue }
        if let d = any as? Double { return Int(d) }
        return nil
    }

    private static func decodeCwd(fromProjectSlug slug: String) -> String? {
        // Prefer percent-decoding: "%2FUsers%2Ffoo" -> "/Users/foo"
        if let decoded = slug.removingPercentEncoding, decoded.contains("/") {
            return decoded
        }
        let cwdFile = "\(sessionsRoot)/\(slug)/.cwd"
        if let s = try? String(contentsOfFile: cwdFile, encoding: .utf8) {
            let t = s.trimmingCharacters(in: .whitespacesAndNewlines)
            if !t.isEmpty { return t }
        }
        return nil
    }

    private static func decodeProjectName(fromProjectSlug slug: String) -> String {
        if let cwd = decodeCwd(fromProjectSlug: slug) {
            return URL(fileURLWithPath: cwd).lastPathComponent
        }
        return slug
    }
}
