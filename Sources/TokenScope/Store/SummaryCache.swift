import Foundation

/// Disk cache of per-file parse results keyed by path, invalidated by (size, mtime).
/// First launch parses everything; subsequent launches only parse changed files.
struct SummaryCache {
    struct Entry: Codable {
        let size: Int64
        let mtime: Date
        let summary: SessionSummary
    }

    private var entries: [String: Entry]
    private var dirty = false
    private let url: URL

    init() {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("TokenScope", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        // v4: corrected Claude context-window sizing (1M detection) and dropped
        // output from context occupancy — bump forces a re-parse for accuracy.
        url = dir.appendingPathComponent("summary-cache-v4.json")
        if let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([String: Entry].self, from: data) {
            entries = decoded
        } else {
            entries = [:]
        }
    }

    func lookup(path: String, size: Int64, mtime: Date) -> SessionSummary? {
        guard let e = entries[path], e.size == size,
              abs(e.mtime.timeIntervalSince(mtime)) < 0.001 else { return nil }
        return e.summary
    }

    mutating func store(path: String, size: Int64, mtime: Date, summary: SessionSummary) {
        entries[path] = Entry(size: size, mtime: mtime, summary: summary)
        dirty = true
    }

    mutating func prune(existingPaths: Set<String>) {
        let before = entries.count
        entries = entries.filter { existingPaths.contains($0.key) }
        if entries.count != before { dirty = true }
    }

    /// Writes the cache only when something changed since the last persist —
    /// encoding ~23k entries every timer cycle for nothing wastes CPU/battery.
    mutating func persist() {
        guard dirty else { return }
        if let data = try? JSONEncoder().encode(entries) {
            try? data.write(to: url, options: .atomic)
            dirty = false
        }
    }
}
