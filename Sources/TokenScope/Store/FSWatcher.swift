import Foundation
import CoreServices

/// Recursive FSEvents watcher over the agent data roots.
/// Delivers the set of directories that changed, debounced by FSEvents latency.
final class FSWatcher {
    private var stream: FSEventStreamRef?
    private let callback: ([String]) -> Void
    private let queue = DispatchQueue(label: "tokenscope.fswatcher")

    init(paths: [String], onChange: @escaping ([String]) -> Void) {
        callback = onChange
        let existing = paths.filter { FileManager.default.fileExists(atPath: $0) }
        guard !existing.isEmpty else { return }

        var context = FSEventStreamContext(
            version: 0,
            info: Unmanaged.passUnretained(self).toOpaque(),
            retain: nil, release: nil, copyDescription: nil
        )

        let streamCallback: FSEventStreamCallback = { _, info, count, eventPaths, _, _ in
            guard let info else { return }
            let watcher = Unmanaged<FSWatcher>.fromOpaque(info).takeUnretainedValue()
            // With kFSEventStreamCreateFlagUseCFTypes, eventPaths is a CFArray of CFString.
            guard let paths = unsafeBitCast(eventPaths, to: CFArray.self) as? [String] else { return }
            watcher.callback(Array(paths.prefix(count)))
        }

        stream = FSEventStreamCreate(
            kCFAllocatorDefault,
            streamCallback,
            &context,
            existing as CFArray,
            FSEventStreamEventId(kFSEventStreamEventIdSinceNow),
            1.0, // latency seconds
            FSEventStreamCreateFlags(kFSEventStreamCreateFlagUseCFTypes)
        )

        if let stream {
            FSEventStreamSetDispatchQueue(stream, queue)
            FSEventStreamStart(stream)
        }
    }

    deinit {
        if let stream {
            FSEventStreamStop(stream)
            FSEventStreamInvalidate(stream)
            FSEventStreamRelease(stream)
        }
    }
}
