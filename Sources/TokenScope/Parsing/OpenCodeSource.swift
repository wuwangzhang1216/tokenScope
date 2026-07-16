import Foundation
import SQLite3

/// Reads opencode's session store: ~/.local/share/opencode/opencode.db (SQLite, WAL).
///
/// Unlike Claude Code / Codex there is no file-per-session transcript: the
/// `session` table carries denormalized token totals, `message`/`part` hold the
/// conversation. Sessions are identified by a synthetic "opencode://<id>" path
/// so they can live alongside file-backed summaries in the store.
enum OpenCodeSource {
    static let rootDir = NSString(string: "~/.local/share/opencode").expandingTildeInPath
    static let dbPath = rootDir + "/opencode.db"
    static let pathPrefix = "opencode://"

    private static let transient = unsafeBitCast(-1, to: sqlite3_destructor_type.self)

    static var databaseExists: Bool {
        FileManager.default.fileExists(atPath: dbPath)
    }

    /// Combined change signature of the db and its WAL sidecar.
    static func changeSignature() -> String {
        let fm = FileManager.default
        var sig = ""
        for p in [dbPath, dbPath + "-wal"] {
            if let attrs = try? fm.attributesOfItem(atPath: p),
               let size = attrs[.size] as? Int64,
               let mtime = attrs[.modificationDate] as? Date {
                sig += "\(size):\(mtime.timeIntervalSince1970);"
            }
        }
        return sig
    }

    private static func openReadOnly() -> OpaquePointer? {
        var db: OpaquePointer?
        guard sqlite3_open_v2(dbPath, &db, SQLITE_OPEN_READONLY, nil) == SQLITE_OK else {
            sqlite3_close(db)
            return nil
        }
        sqlite3_busy_timeout(db, 500)
        return db
    }

    private static func text(_ stmt: OpaquePointer?, _ col: Int32) -> String? {
        guard let c = sqlite3_column_text(stmt, col) else { return nil }
        return String(cString: c)
    }

    // MARK: - Summaries

    static func loadSummaries() -> [String: SessionSummary] {
        guard let db = openReadOnly() else { return [:] }
        defer { sqlite3_close(db) }

        let sql = """
            SELECT s.id, s.directory, s.title, s.slug, s.model,
                   s.time_created, s.time_updated,
                   s.tokens_input, s.tokens_output, s.tokens_reasoning,
                   s.tokens_cache_read, s.tokens_cache_write,
                   (SELECT COUNT(*) FROM message m WHERE m.session_id = s.id),
                   s.cost
            FROM session s
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [:] }
        defer { sqlite3_finalize(stmt) }

        var result: [String: SessionSummary] = [:]
        while sqlite3_step(stmt) == SQLITE_ROW {
            guard let id = text(stmt, 0) else { continue }
            let directory = text(stmt, 1)
            let title = text(stmt, 2) ?? ""
            let slug = text(stmt, 3) ?? ""
            var model: String?
            if let modelJSON = text(stmt, 4),
               let obj = (try? JSONSerialization.jsonObject(with: Data(modelJSON.utf8))) as? [String: Any] {
                model = obj["id"] as? String
            }
            let created = Date(timeIntervalSince1970: Double(sqlite3_column_int64(stmt, 5)) / 1000)
            let updated = Date(timeIntervalSince1970: Double(sqlite3_column_int64(stmt, 6)) / 1000)
            let input = Int(sqlite3_column_int64(stmt, 7))
            let output = Int(sqlite3_column_int64(stmt, 8))
            let reasoning = Int(sqlite3_column_int64(stmt, 9))
            let cacheRead = Int(sqlite3_column_int64(stmt, 10))
            let cacheWrite = Int(sqlite3_column_int64(stmt, 11))
            let messageCount = Int(sqlite3_column_int64(stmt, 12))
            let cost = sqlite3_column_double(stmt, 13)

            let tokens = ModelTokens(
                input: input,
                output: output + reasoning,
                cacheRead: cacheRead,
                cacheWrite5m: cacheWrite,
                cacheWrite1h: 0
            )
            let path = pathPrefix + id
            result[path] = SessionSummary(
                agent: .openCode,
                sessionId: id,
                filePath: path,
                projectName: directory.map { URL(fileURLWithPath: $0).lastPathComponent } ?? "opencode",
                cwd: directory,
                title: title.isEmpty ? slug : title,
                model: model,
                firstTimestamp: created,
                lastTimestamp: updated,
                inputTokens: input,
                outputTokens: output + reasoning,
                cacheReadTokens: cacheRead,
                cacheCreationTokens: cacheWrite,
                totalTokens: input + output + reasoning + cacheRead + cacheWrite,
                messageCount: messageCount,
                contextTokens: nil,
                contextWindow: nil,
                modelUsage: [model ?? "unknown": tokens],
                recordedCostUSD: cost > 0 ? cost : nil,
                fileSize: 0,
                fileMtime: updated
            )
        }
        return result
    }

    // MARK: - Conversation

    static func loadConversation(sessionID: String) -> [ChatMessage] {
        guard let db = openReadOnly() else { return [] }
        defer { sqlite3_close(db) }

        let sql = """
            SELECT m.data, p.data
            FROM message m JOIN part p ON p.message_id = m.id
            WHERE m.session_id = ?
            ORDER BY m.time_created, p.id
            LIMIT 4000
            """
        var stmt: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK else { return [] }
        defer { sqlite3_finalize(stmt) }
        sqlite3_bind_text(stmt, 1, sessionID, -1, transient)

        var messages: [ChatMessage] = []
        var nextId = 0
        while sqlite3_step(stmt) == SQLITE_ROW, messages.count < ConversationLoader.maxMessages {
            guard let messageJSON = text(stmt, 0), let partJSON = text(stmt, 1),
                  let m = (try? JSONSerialization.jsonObject(with: Data(messageJSON.utf8))) as? [String: Any],
                  let p = (try? JSONSerialization.jsonObject(with: Data(partJSON.utf8))) as? [String: Any]
            else { continue }

            let role = m["role"] as? String
            var timestamp: Date?
            if let time = m["time"] as? [String: Any], let ms = time["created"] as? Double {
                timestamp = Date(timeIntervalSince1970: ms / 1000)
            }

            switch p["type"] as? String {
            case "text":
                guard let t = (p["text"] as? String)?.trimmingCharacters(in: .whitespacesAndNewlines),
                      !t.isEmpty else { continue }
                messages.append(ChatMessage(
                    id: nextId,
                    role: role == "user" ? .user : .assistant,
                    text: String(t.prefix(4_000)),
                    timestamp: timestamp
                ))
                nextId += 1
            case "tool":
                if let name = p["tool"] as? String {
                    messages.append(ChatMessage(id: nextId, role: .tool, text: name, timestamp: timestamp))
                    nextId += 1
                }
            default:
                break
            }
        }
        return messages
    }
}
