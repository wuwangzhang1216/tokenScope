import Foundation

/// Streams complete JSONL lines from a file starting at a byte offset.
/// Tolerates partially-written trailing lines (common while an agent is mid-write).
enum JSONLReader {
    /// Reads from `offset`, invoking `handler` for every line (without the newline).
    /// The handler returns whether it successfully consumed the line (i.e. it was
    /// complete, parseable JSON — or knowably complete and uninteresting).
    ///
    /// Newline-terminated lines always advance the returned offset. A trailing
    /// remainder without a newline is offered too, but only advances the offset
    /// if the handler consumed it — so a partially-written final line is retried
    /// on the next call instead of being skipped or double-counted.
    @discardableResult
    static func forEachLine(
        path: String,
        from offset: UInt64 = 0,
        shouldStop: (() -> Bool)? = nil,
        handler: (Data) -> Bool
    ) -> UInt64 {
        guard let fh = FileHandle(forReadingAtPath: path) else { return offset }
        defer { try? fh.close() }

        do { try fh.seek(toOffset: offset) } catch { return offset }

        var consumed = offset
        var buffer = Data()
        let chunkSize = 1 << 20 // 1 MiB

        // autoreleasepool per chunk: JSONSerialization spews autoreleased temporaries;
        // without draining, a multi-GB scan accumulates gigabytes of dead objects.
        var done = false
        while !done {
            if shouldStop?() == true { return consumed }
            autoreleasepool {
                let chunk: Data
                do {
                    chunk = try fh.read(upToCount: chunkSize) ?? Data()
                } catch {
                    done = true
                    return
                }
                if chunk.isEmpty {
                    done = true
                    return
                }
                buffer.append(chunk)

                var searchStart = buffer.startIndex
                while let nl = buffer[searchStart...].firstIndex(of: 0x0A) {
                    let line = buffer[searchStart..<nl]
                    if !line.isEmpty {
                        _ = handler(Data(line))
                    }
                    consumed += UInt64(nl - searchStart + 1)
                    searchStart = buffer.index(after: nl)
                }
                buffer.removeSubrange(buffer.startIndex..<searchStart)
            }
        }

        // Trailing bytes with no newline: a complete-but-unterminated final line
        // (writer crashed, or writes the newline separately) or a mid-write partial.
        if !buffer.isEmpty, buffer.last == UInt8(ascii: "}"), handler(Data(buffer)) {
            consumed += UInt64(buffer.count)
        }
        return consumed
    }
}

enum ISO8601 {
    private static let withFraction: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return f
    }()
    private static let plain: ISO8601DateFormatter = {
        let f = ISO8601DateFormatter()
        f.formatOptions = [.withInternetDateTime]
        return f
    }()

    static func parse(_ s: String?) -> Date? {
        guard let s else { return nil }
        return withFraction.date(from: s) ?? plain.date(from: s)
    }
}
