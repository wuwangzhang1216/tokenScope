import Foundation

// `TokenScope --benchmark` runs a headless scan and prints what the app would
// show — used to verify parsing against real data without launching the GUI.
if CommandLine.arguments.contains("--benchmark") {
    runScanBenchmark()
    exit(0)
}

// `TokenScope --opencode-check` prints what the opencode SQLite source yields.
if CommandLine.arguments.contains("--opencode-check") {
    let summaries = OpenCodeSource.loadSummaries()
    print("opencode 会话数: \(summaries.count)")
    for s in summaries.values.sorted(by: { $0.totalTokens > $1.totalTokens }) {
        print("  \(s.totalTokens.tokenAbbreviated)\t\(s.projectName)\t\(s.model ?? "?")\t\(s.title.prefix(40))\t消息 \(s.messageCount)")
        let convo = ConversationLoader.load(s)
        print("    对话条目: \(convo.count)，首条: \(convo.first.map { "\($0.role): \($0.text.prefix(40))" } ?? "-")")
    }
    exit(0)
}

// `TokenScope --render <dir>` renders each panel tab to PNGs for UI verification.
if let i = CommandLine.arguments.firstIndex(of: "--render"),
   CommandLine.arguments.count > i + 1 {
    let dir = CommandLine.arguments[i + 1]
    MainActor.assumeIsolated { runRenderMode(outputDir: dir) }
    exit(0)
}

// `TokenScope --demo <scene>` walks the panel through one scripted take for
// screen recording, on fabricated data. See DemoMode.swift.
if let i = CommandLine.arguments.firstIndex(of: "--demo") {
    let name = CommandLine.arguments.count > i + 1 ? CommandLine.arguments[i + 1] : "tour"
    guard let scene = DemoScene(rawValue: name) else {
        FileHandle.standardError.write(
            "unknown scene \(name) — one of: \(DemoScene.allCases.map(\.rawValue).joined(separator: ", "))\n"
                .data(using: .utf8)!)
        exit(2)
    }
    MainActor.assumeIsolated { runDemoMode(scene: scene) }
    exit(0)
}

TokenScopeApp.main()
