import Foundation

protocol SessionParser: AnyObject {
    var filePath: String { get }
    func parseIncrement()
    func summary(fileSize: Int64, fileMtime: Date) -> SessionSummary
}

extension ClaudeSessionParser: SessionParser {}
extension CodexSessionParser: SessionParser {}

/// Scans agent data roots, keeps per-session summaries up to date, tails active
/// sessions in near-real-time, and publishes snapshots to the UI.
///
/// Claude Code subagent transcripts (<session-uuid>/subagents/**/agent-*.jsonl)
/// carry usage that is NOT in the main session file; they are tracked as separate
/// files internally and folded into their parent session at publish time.
final class UsageStore {
    struct Snapshot {
        var sessions: [SessionSummary]
        var activeTasks: [ActiveTask]
        var scanning: Bool
    }

    static let claudeRoot = NSString(string: "~/.claude/projects").expandingTildeInPath
    static let claudePidDir = NSString(string: "~/.claude/sessions").expandingTildeInPath
    static let codexRoot = NSString(string: "~/.codex/sessions").expandingTildeInPath
    static let codexArchivedRoot = NSString(string: "~/.codex/archived_sessions").expandingTildeInPath
    static let codexIndexPath = NSString(string: "~/.codex/session_index.jsonl").expandingTildeInPath

    static var scanRoots: [(root: String, agent: AgentKind)] {
        [(claudeRoot, .claudeCode), (codexRoot, .codex), (codexArchivedRoot, .codex)]
    }

    /// A session is "running" if its file was written to within this window
    /// (or, for Claude, if the owning CLI process is still alive).
    static let activeWindow: TimeInterval = 120

    private let queue = DispatchQueue(label: "tokenscope.store", qos: .utility)
    // lazy: decoding a ~20MB cache JSON must happen on the store queue, not at
    // AppState init on the main thread.
    private lazy var cache = SummaryCache()
    private var summaries: [String: SessionSummary] = [:]
    private var claudePathBySessionId: [String: String] = [:]
    private var activeParsers: [String: SessionParser] = [:]
    private var curves: [String: [UsagePoint]] = [:]
    private var watcher: FSWatcher?
    private var timer: DispatchSourceTimer?
    private var lastCachePersist = Date.distantPast

    /// Called on the main queue with every new snapshot.
    var onUpdate: ((Snapshot) -> Void)?

    func start() {
        queue.async { [self] in
            publish(scanning: true)
            reloadCodexIndex()
            fullScan()
            refreshOpenCode(force: true)
            refreshGrok(force: true)
            refreshActiveSessions()
            publish(scanning: false)

            watcher = FSWatcher(
                paths: Self.scanRoots.map(\.root)
                    + [OpenCodeSource.rootDir, GrokSource.sessionsRoot, GrokSource.rootDir + "/logs"]
            ) { [weak self] dirs in
                self?.queue.async { self?.handleFSEvents(dirs: dirs) }
            }

            let t = DispatchSource.makeTimerSource(queue: queue)
            t.schedule(deadline: .now() + 2, repeating: 2.0)
            t.setEventHandler { [weak self] in self?.tick() }
            t.resume()
            timer = t
        }
    }

    // MARK: - File layout helpers

    /// Main session file a Claude subagent transcript belongs to, or nil.
    static func parentSessionPath(of path: String) -> String? {
        guard let range = path.range(of: "/subagents/") else { return nil }
        return String(path[path.startIndex..<range.lowerBound]) + ".jsonl"
    }

    private static func isTrackable(fileName: String) -> Bool {
        fileName.hasSuffix(".jsonl") && fileName != "journal.jsonl"
    }

    private func allSessionFiles() -> [(path: String, agent: AgentKind)] {
        var result: [(String, AgentKind)] = []
        let fm = FileManager.default
        for (root, agent) in Self.scanRoots {
            guard let en = fm.enumerator(atPath: root) else { continue }
            for case let rel as String in en {
                guard Self.isTrackable(fileName: (rel as NSString).lastPathComponent) else { continue }
                result.append(("\(root)/\(rel)", agent))
            }
        }
        return result
    }

    /// id -> thread display name from ~/.codex/session_index.jsonl (last entry per id wins).
    private var codexThreadNames: [String: String] = [:]

    private func reloadCodexIndex() {
        var names: [String: String] = [:]
        JSONLReader.forEachLine(path: Self.codexIndexPath) { line in
            guard let obj = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any],
                  let id = obj["id"] as? String,
                  let name = obj["thread_name"] as? String else { return true }
            let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if !cleaned.isEmpty { names[id] = String(cleaned.prefix(200)) }
            return true
        }
        codexThreadNames = names
    }

    private static func stat(_ path: String) -> (size: Int64, mtime: Date)? {
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: path),
              let size = attrs[.size] as? Int64,
              let mtime = attrs[.modificationDate] as? Date else { return nil }
        return (size, mtime)
    }

    private func makeParser(path: String, agent: AgentKind) -> SessionParser {
        switch agent {
        case .claudeCode: return ClaudeSessionParser(filePath: path)
        case .codex, .openCode: return CodexSessionParser(filePath: path)
        // .openCode / .grok never reach here — they are directory/DB-backed,
        // not single-file parsers — but the switch must stay total.
        case .grok: return CodexSessionParser(filePath: path)
        }
    }

    // MARK: - opencode (SQLite-backed, no per-file parsers)

    private var opencodeSummaries: [String: SessionSummary] = [:]
    private var opencodeSignature = ""

    /// Reloads opencode sessions when the database (or its WAL) changed.
    /// Returns true if anything was updated.
    @discardableResult
    private func refreshOpenCode(force: Bool = false) -> Bool {
        guard OpenCodeSource.databaseExists else { return false }
        let sig = OpenCodeSource.changeSignature()
        guard force || sig != opencodeSignature else { return false }
        opencodeSignature = sig
        opencodeSummaries = OpenCodeSource.loadSummaries()
        return true
    }

    // MARK: - Grok (~/.grok/sessions, directory-backed)

    private var grokSummaries: [String: SessionSummary] = [:]
    private var grokSignature = ""

    /// Reloads Grok sessions when summaries/updates or the unified log changed.
    @discardableResult
    private func refreshGrok(force: Bool = false) -> Bool {
        guard GrokSource.sessionsExist else { return false }
        let sig = GrokSource.changeSignature()
        guard force || sig != grokSignature else { return false }
        grokSignature = sig
        grokSummaries = GrokSource.loadSummaries()
        return true
    }

    private func record(summary: SessionSummary, path: String) {
        summaries[path] = summary
        if summary.agent == .claudeCode, !path.contains("/subagents/") {
            claudePathBySessionId[summary.sessionId] = path
        }
    }

    // MARK: - Scanning

    private func fullScan() {
        let files = allSessionFiles()
        var toParse: [(path: String, agent: AgentKind, size: Int64, mtime: Date)] = []

        for (path, agent) in files {
            guard let st = Self.stat(path) else { continue }
            if let cached = cache.lookup(path: path, size: st.size, mtime: st.mtime) {
                record(summary: cached, path: path)
            } else {
                toParse.append((path, agent, st.size, st.mtime))
            }
        }

        // Parse cache misses concurrently; each file is independent.
        let lock = NSLock()
        DispatchQueue.concurrentPerform(iterations: toParse.count) { i in
            let item = toParse[i]
            let parser = self.makeParser(path: item.path, agent: item.agent)
            autoreleasepool { parser.parseIncrement() }
            let summary = parser.summary(fileSize: item.size, fileMtime: item.mtime)
            lock.lock()
            self.record(summary: summary, path: item.path)
            self.cache.store(path: item.path, size: item.size, mtime: item.mtime, summary: summary)
            // Keep the parser if the session looks live so tailing stays incremental.
            if Date().timeIntervalSince(item.mtime) < Self.activeWindow {
                self.activeParsers[item.path] = parser
            }
            lock.unlock()
        }

        let existing = Set(files.map(\.path))
        summaries = summaries.filter { existing.contains($0.key) }
        cache.prune(existingPaths: existing)
        cache.persist()
        lastCachePersist = Date()
    }

    // MARK: - Live session detection

    /// Session ids of Claude Code processes that are still alive
    /// (from ~/.claude/sessions/<pid>.json, verified with kill -0).
    private func liveClaudeSessionIds() -> Set<String> {
        var ids: Set<String> = []
        let fm = FileManager.default
        guard let names = try? fm.contentsOfDirectory(atPath: Self.claudePidDir) else { return ids }
        for name in names where name.hasSuffix(".json") {
            let path = "\(Self.claudePidDir)/\(name)"
            guard let data = fm.contents(atPath: path),
                  let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any],
                  let pid = obj["pid"] as? Int32,
                  let sessionId = obj["sessionId"] as? String else { continue }
            if kill(pid, 0) == 0 { ids.insert(sessionId) }
        }
        return ids
    }

    /// Ensures live sessions have a tailing parser attached.
    private func refreshActiveSessions() {
        for sessionId in liveClaudeSessionIds() {
            guard let path = claudePathBySessionId[sessionId],
                  activeParsers[path] == nil else { continue }
            attachParser(path: path, agent: .claudeCode)
        }
    }

    /// Creates a parser for `path`, parses it fully, and marks it active.
    private func attachParser(path: String, agent: AgentKind) {
        guard let st = Self.stat(path) else { return }
        let parser = makeParser(path: path, agent: agent)
        parser.parseIncrement()
        let summary = parser.summary(fileSize: st.size, fileMtime: st.mtime)
        record(summary: summary, path: path)
        cache.store(path: path, size: st.size, mtime: st.mtime, summary: summary)
        activeParsers[path] = parser
    }

    // MARK: - Live updates

    private var tickCount = 0
    /// Active paths that were idle (mtime past activeWindow) last tick —
    /// crossing the threshold forces a publish for the running/idle UI flip.
    private var lastIdlePaths: Set<String> = []

    private func tick() {
        tickCount += 1
        var changed = false
        let now = Date()

        // Re-check for newly started Claude processes every ~10s,
        // opencode DB / Grok sessions every ~10s, Codex thread names every ~60s.
        if tickCount % 5 == 0 {
            refreshActiveSessions()
            if refreshOpenCode() { changed = true }
            if refreshGrok() { changed = true }
        }
        if tickCount % 30 == 0 { reloadCodexIndex() }
        let liveIds: Set<String> = liveClaudeSessionIds()

        for (path, parser) in activeParsers {
            guard let st = Self.stat(path) else {
                // File deleted or moved (e.g. Codex archiving) — drop it entirely;
                // the archived copy is discovered as its own file.
                activeParsers.removeValue(forKey: path)
                summaries.removeValue(forKey: path)
                curves.removeValue(forKey: path)
                changed = true
                continue
            }
            let previous = summaries[path]
            var activeParser = parser
            if let prev = previous, st.size < prev.fileSize {
                // File shrank (truncated/replaced): the old offset is past EOF.
                activeParser = makeParser(path: path, agent: prev.agent)
                activeParsers[path] = activeParser
                curves[path] = []
            }
            if st.size != previous?.fileSize || st.mtime != previous?.fileMtime {
                activeParser.parseIncrement()
                let summary = activeParser.summary(fileSize: st.size, fileMtime: st.mtime)
                record(summary: summary, path: path)
                cache.store(path: path, size: st.size, mtime: st.mtime, summary: summary)
                changed = true
            }

            // Retire parsers whose session is clearly over.
            if now.timeIntervalSince(st.mtime) > Self.activeWindow {
                let sessionId = summaries[path]?.sessionId ?? ""
                let pidAlive = summaries[path]?.agent == .claudeCode && liveIds.contains(sessionId)
                let parentAlive = Self.parentSessionPath(of: path).flatMap { parent in
                    summaries[parent].map { liveIds.contains($0.sessionId) }
                } ?? false
                if !pidAlive && !parentAlive {
                    activeParsers.removeValue(forKey: path)
                    changed = true
                }
            }
        }

        // The UI derives running/idle from fileMtime vs activeWindow; publish
        // when any session crosses that threshold so the panel flips promptly
        // instead of waiting for the next content change (up to 60s away).
        let idleNow = Set(activeParsers.keys.filter { path in
            guard let s = summaries[path] else { return false }
            return now.timeIntervalSince(s.fileMtime) > Self.activeWindow
        })
        if idleNow != lastIdlePaths {
            lastIdlePaths = idleNow
            changed = true
        }

        if changed || now.timeIntervalSince(lastCachePersist) > 60 {
            if now.timeIntervalSince(lastCachePersist) > 60 {
                cache.persist()
                lastCachePersist = now
            }
            publish(scanning: false)
        }
    }

    private func handleFSEvents(dirs: [String]) {
        var changed = false
        let fm = FileManager.default
        if dirs.contains(where: { $0.hasPrefix(OpenCodeSource.rootDir) }), refreshOpenCode() {
            changed = true
        }
        if dirs.contains(where: {
            $0.hasPrefix(GrokSource.sessionsRoot) || $0.hasPrefix(GrokSource.rootDir + "/logs")
        }), refreshGrok() {
            changed = true
        }
        for dir in Set(dirs)
        where !dir.hasPrefix(OpenCodeSource.rootDir)
            && !dir.hasPrefix(GrokSource.rootDir) {
            // Evict tracked files that vanished from this directory
            // (Codex archiving MOVES rollouts out of sessions/).
            let dirPrefix = dir.hasSuffix("/") ? dir : dir + "/"
            for path in summaries.keys
            where path.hasPrefix(dirPrefix) && !fm.fileExists(atPath: path) {
                summaries.removeValue(forKey: path)
                activeParsers.removeValue(forKey: path)
                curves.removeValue(forKey: path)
                changed = true
            }
            guard let names = try? fm.contentsOfDirectory(atPath: dir) else { continue }
            for name in names where Self.isTrackable(fileName: name) {
                let path = "\(dir)/\(name)".replacingOccurrences(of: "//", with: "/")
                guard activeParsers[path] == nil, let st = Self.stat(path) else { continue }
                let known = summaries[path]
                guard known == nil || known!.fileSize != st.size || known!.fileMtime != st.mtime else { continue }

                let agent: AgentKind = path.hasPrefix(Self.claudeRoot) ? .claudeCode : .codex
                if Date().timeIntervalSince(st.mtime) < Self.activeWindow {
                    attachParser(path: path, agent: agent)
                } else {
                    let parser = makeParser(path: path, agent: agent)
                    parser.parseIncrement()
                    let summary = parser.summary(fileSize: st.size, fileMtime: st.mtime)
                    record(summary: summary, path: path)
                    cache.store(path: path, size: st.size, mtime: st.mtime, summary: summary)
                }
                changed = true
            }
        }
        if changed { publish(scanning: false) }
    }

    // MARK: - Publishing

    /// Folds subagent-file summaries into their parent sessions and returns
    /// the merged view: (sessions for display/stats, set of active session paths).
    private func mergedView() -> (sessions: [String: SessionSummary], activePaths: Set<String>) {
        var merged: [String: SessionSummary] = [:]
        var orphans: [SessionSummary] = []

        for (path, s) in summaries {
            if Self.parentSessionPath(of: path) == nil { merged[path] = s }
        }
        for (path, s) in summaries {
            guard let parentPath = Self.parentSessionPath(of: path) else { continue }
            if var parent = merged[parentPath] {
                parent.inputTokens += s.inputTokens
                parent.outputTokens += s.outputTokens
                parent.cacheReadTokens += s.cacheReadTokens
                parent.cacheCreationTokens += s.cacheCreationTokens
                parent.totalTokens += s.totalTokens
                parent.messageCount += s.messageCount
                if let childUsage = s.modelUsage {
                    var usage = parent.modelUsage ?? [:]
                    for (m, t) in childUsage {
                        usage[m] = (usage[m] ?? ModelTokens()) + t
                    }
                    parent.modelUsage = usage
                }
                if s.fileMtime > parent.fileMtime { parent.fileMtime = s.fileMtime }
                if let l = s.lastTimestamp, l > (parent.lastTimestamp ?? .distantPast) {
                    parent.lastTimestamp = l
                }
                merged[parentPath] = parent
            } else {
                orphans.append(s)
            }
        }
        for o in orphans { merged[o.filePath] = o }

        // Prefer Codex's own thread names over first-message titles.
        if !codexThreadNames.isEmpty {
            for (path, s) in merged where s.agent == .codex {
                if let name = codexThreadNames[s.sessionId] {
                    var updated = s
                    updated.title = name
                    merged[path] = updated
                }
            }
        }

        var activePaths: Set<String> = []
        for path in activeParsers.keys {
            let target = Self.parentSessionPath(of: path) ?? path
            if merged[target] != nil { activePaths.insert(target) }
        }

        // opencode sessions are DB-backed: merge them in and treat recently
        // updated ones as running.
        let now = Date()
        for (path, s) in opencodeSummaries {
            merged[path] = s
            if let last = s.lastTimestamp, now.timeIntervalSince(last) < Self.activeWindow {
                activePaths.insert(path)
            }
        }

        // Grok sessions are directory-backed; live PIDs from active_sessions.json
        // win over the mtime window when available.
        let liveGrok = GrokSource.liveSessionIds()
        for (path, s) in grokSummaries {
            merged[path] = s
            if liveGrok.contains(s.sessionId)
                || (s.lastTimestamp.map { now.timeIntervalSince($0) < Self.activeWindow } ?? false)
                || now.timeIntervalSince(s.fileMtime) < Self.activeWindow {
                activePaths.insert(path)
            }
        }
        return (merged, activePaths)
    }

    /// TokenPredictor sorts ~23k historical totals; rebuilding that every 2s tick
    /// is wasted work — the historical pool only shifts when sessions come or go.
    private var predictorCache: (key: Int, predictor: TokenPredictor)?

    private func publish(scanning: Bool) {
        let (merged, activePaths) = mergedView()
        let now = Date()

        var hasher = Hasher()
        hasher.combine(merged.count)
        for p in activePaths.sorted() { hasher.combine(p) }
        let key = hasher.finalize()

        let predictor: TokenPredictor
        if let c = predictorCache, c.key == key {
            predictor = c.predictor
        } else {
            let historical = merged.values.filter { !activePaths.contains($0.filePath) }
            predictor = TokenPredictor(historical: Array(historical))
            predictorCache = (key, predictor)
        }

        // Advance live curves on the merged totals.
        for path in activePaths {
            guard let s = merged[path] else { continue }
            var curve = curves[path] ?? []
            if curve.last?.totalTokens != s.totalTokens || curve.isEmpty {
                curve.append(UsagePoint(time: now, totalTokens: s.totalTokens))
                if curve.count > 600 { curve.removeFirst(curve.count - 600) }
                curves[path] = curve
            }
        }
        curves = curves.filter { activePaths.contains($0.key) }

        // Stable ordering (newest task first, path as tiebreak) — sorting by
        // mtime would reshuffle the cards on every tick.
        let active = activePaths.compactMap { path -> ActiveTask? in
            guard let s = merged[path] else { return nil }
            return ActiveTask(
                summary: s,
                curve: curves[path] ?? [],
                prediction: predictor.predict(for: s)
            )
        }.sorted {
            let a = $0.summary.firstTimestamp ?? $0.summary.fileMtime
            let b = $1.summary.firstTimestamp ?? $1.summary.fileMtime
            if a != b { return a > b }
            return $0.summary.filePath < $1.summary.filePath
        }

        let snapshot = Snapshot(sessions: Array(merged.values), activeTasks: active, scanning: scanning)
        DispatchQueue.main.async { [onUpdate] in
            onUpdate?(snapshot)
        }
    }
}
