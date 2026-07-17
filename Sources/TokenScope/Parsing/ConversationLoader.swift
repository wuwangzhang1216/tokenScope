import Foundation

struct ChatMessage: Identifiable {
    enum Role { case user, assistant, tool }
    let id: Int
    let role: Role
    let text: String
    let timestamp: Date?
}

/// On-demand full-transcript reader for the conversation viewer.
/// Bounded: skips oversized lines and caps the number of rendered messages.
enum ConversationLoader {
    static let maxMessages = 1_500
    static let maxLineBytes = 1 << 20

    static func load(_ summary: SessionSummary) -> [ChatMessage] {
        switch summary.agent {
        case .claudeCode: return loadClaude(path: summary.filePath)
        case .codex: return loadCodex(path: summary.filePath)
        case .openCode:
            return coalesceTools(OpenCodeSource.loadConversation(sessionID: summary.sessionId))
        case .grok:
            return coalesceTools(GrokSource.loadConversation(sessionID: summary.sessionId))
        }
    }

    // MARK: - Claude Code

    private static func loadClaude(path: String) -> [ChatMessage] {
        var messages: [ChatMessage] = []
        var nextId = 0
        JSONLReader.forEachLine(path: path, shouldStop: { messages.count >= maxMessages }) { line in
            guard messages.count < maxMessages, line.count < maxLineBytes,
                  let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
                  let type = obj["type"] as? String,
                  (obj["isSidechain"] as? Bool) != true
            else { return true }
            let ts = ISO8601.parse(obj["timestamp"] as? String)
            guard let message = obj["message"] as? [String: Any] else { return true }

            switch type {
            case "user":
                if let t = ClaudeSessionParser.plainText(fromUserContent: message["content"]) {
                    messages.append(ChatMessage(id: nextId, role: .user, text: t, timestamp: ts))
                    nextId += 1
                }
            case "assistant":
                guard let blocks = message["content"] as? [[String: Any]] else { return true }
                for block in blocks {
                    switch block["type"] as? String {
                    case "text":
                        if let t = trimmed(block["text"] as? String) {
                            messages.append(ChatMessage(id: nextId, role: .assistant, text: t, timestamp: ts))
                            nextId += 1
                        }
                    case "tool_use":
                        if let name = block["name"] as? String {
                            messages.append(ChatMessage(id: nextId, role: .tool, text: name, timestamp: ts))
                            nextId += 1
                        }
                    default:
                        break
                    }
                }
            default:
                break
            }
            return true
        }
        return coalesceTools(messages)
    }

    // MARK: - Codex

    private static func loadCodex(path: String) -> [ChatMessage] {
        var eventMessages: [ChatMessage] = []
        var itemMessages: [ChatMessage] = []
        var nextId = 0

        JSONLReader.forEachLine(
            path: path,
            shouldStop: { eventMessages.count >= maxMessages || itemMessages.count >= maxMessages }
        ) { line in
            guard eventMessages.count < maxMessages, itemMessages.count < maxMessages,
                  line.count < maxLineBytes,
                  let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
                  let type = obj["type"] as? String,
                  let payload = obj["payload"] as? [String: Any]
            else { return true }
            let ts = ISO8601.parse(obj["timestamp"] as? String)

            if type == "event_msg" {
                switch payload["type"] as? String {
                case "user_message":
                    if let t = CodexSessionParser.cleanUserText(payload["message"] as? String) ??
                                trimmedIfHuman(payload["message"] as? String) {
                        eventMessages.append(ChatMessage(id: nextId, role: .user, text: t, timestamp: ts))
                        nextId += 1
                    }
                case "agent_message":
                    if let t = trimmed(payload["message"] as? String) {
                        eventMessages.append(ChatMessage(id: nextId, role: .assistant, text: t, timestamp: ts))
                        nextId += 1
                    }
                default:
                    break
                }
            } else if type == "response_item" {
                let pType = payload["type"] as? String
                if pType == "message", let role = payload["role"] as? String,
                   let content = payload["content"] as? [[String: Any]] {
                    for block in content {
                        let bType = block["type"] as? String
                        guard bType == "input_text" || bType == "output_text",
                              let t = trimmedIfHuman(block["text"] as? String) else { continue }
                        itemMessages.append(ChatMessage(
                            id: nextId,
                            role: role == "user" ? .user : .assistant,
                            text: t, timestamp: ts))
                        nextId += 1
                    }
                } else if pType == "function_call", let name = payload["name"] as? String {
                    itemMessages.append(ChatMessage(id: nextId, role: .tool, text: name, timestamp: ts))
                    nextId += 1
                }
            }
            return true
        }

        // Newer rollouts stream clean chat via event_msg; older ones only have response_item.
        let chosen = eventMessages.filter { $0.role != .tool }.isEmpty ? itemMessages : eventMessages
        return coalesceTools(chosen)
    }

    // MARK: - Helpers

    private static func trimmed(_ s: String?) -> String? {
        guard let t = s?.trimmingCharacters(in: .whitespacesAndNewlines), !t.isEmpty else { return nil }
        return String(t.prefix(4_000))
    }

    /// Like trimmed(), but drops synthetic envelopes (<environment_context> etc.).
    private static func trimmedIfHuman(_ s: String?) -> String? {
        guard let t = trimmed(s) else { return nil }
        if t.hasPrefix("<") || t.hasPrefix("Caveat:") { return nil }
        return t
    }

    /// Collapses consecutive tool calls into one "🔧 A, B ×3" row.
    private static func coalesceTools(_ messages: [ChatMessage]) -> [ChatMessage] {
        var result: [ChatMessage] = []
        var pendingTools: [String] = []
        var pendingTs: Date?

        func flush() {
            guard !pendingTools.isEmpty else { return }
            var counts: [String: Int] = [:]
            var order: [String] = []
            for t in pendingTools where counts.updateValue((counts[t] ?? 0) + 1, forKey: t) == nil {
                order.append(t)
            }
            let text = order.map { counts[$0]! > 1 ? "\($0) ×\(counts[$0]!)" : $0 }.joined(separator: ", ")
            result.append(ChatMessage(id: (result.last?.id ?? -1) + 1_000_000, role: .tool, text: text, timestamp: pendingTs))
            pendingTools = []
            pendingTs = nil
        }

        for m in messages {
            if m.role == .tool {
                pendingTools.append(m.text)
                pendingTs = pendingTs ?? m.timestamp
            } else {
                flush()
                result.append(m)
            }
        }
        flush()
        return result
    }
}
