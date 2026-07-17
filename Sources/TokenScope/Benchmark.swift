import Foundation

/// Headless verification: scan everything, print timing + aggregate numbers.
func runScanBenchmark() {
    let fm = FileManager.default
    var files: [(String, AgentKind)] = []
    for (root, agent) in UsageStore.scanRoots {
        guard let en = fm.enumerator(atPath: root) else { continue }
        for case let rel as String in en where rel.hasSuffix(".jsonl") && !rel.hasSuffix("journal.jsonl") {
            files.append(("\(root)/\(rel)", agent))
        }
    }
    print("发现 \(files.count) 个会话文件")

    let start = Date()
    let lock = NSLock()
    var summaries: [SessionSummary] = []

    DispatchQueue.concurrentPerform(iterations: files.count) { i in
        let (path, agent) = files[i]
        guard let attrs = try? fm.attributesOfItem(atPath: path),
              let size = attrs[.size] as? Int64,
              let mtime = attrs[.modificationDate] as? Date else { return }
        let parser: SessionParser = agent == .claudeCode
            ? ClaudeSessionParser(filePath: path)
            : CodexSessionParser(filePath: path)
        autoreleasepool { parser.parseIncrement() }
        let s = parser.summary(fileSize: size, fileMtime: mtime)
        lock.lock(); summaries.append(s); lock.unlock()
    }

    let elapsed = Date().timeIntervalSince(start)
    let totalBytes = summaries.reduce(Int64(0)) { $0 + $1.fileSize }
    print(String(format: "扫描耗时 %.1fs，共 %.2f GB", elapsed, Double(totalBytes) / 1e9))

    // Directory/DB-backed agents (not in scanRoots file walk).
    summaries.append(contentsOf: OpenCodeSource.loadSummaries().values)
    summaries.append(contentsOf: GrokSource.loadSummaries().values)

    for agent in AgentKind.allCases {
        let subset = summaries.filter { $0.agent == agent }
        let total = subset.reduce(0) { $0 + $1.totalTokens }
        let output = subset.reduce(0) { $0 + $1.outputTokens }
        let cost = subset.compactMap { Pricing.cost(of: $0)?.usd }.reduce(0, +)
        print("\n[\(agent.displayName)] 会话数 \(subset.count)  总 tokens \(total.tokenAbbreviated)  输出 tokens \(output.tokenAbbreviated)  成本 ≈\(cost.usdAbbreviated)")
        var modelTotals: [String: (tokens: Int, cost: Double)] = [:]
        for s in subset {
            guard let usage = s.modelUsage else { continue }
            for (m, t) in usage {
                var e = modelTotals[m] ?? (0, 0)
                e.tokens += t.input + t.output + t.cacheRead + t.cacheWrite5m + t.cacheWrite1h
                e.cost += Pricing.cost(model: m, tokens: t) ?? 0
                modelTotals[m] = e
            }
        }
        for (m, e) in modelTotals.sorted(by: { $0.value.cost > $1.value.cost }) where e.tokens > 1_000_000 {
            print("    \(m): \(e.tokens.tokenAbbreviated) tokens ≈\(e.cost.usdAbbreviated)")
        }
        let top = subset.sorted { $0.totalTokens > $1.totalTokens }.prefix(5)
        for s in top {
            print("  \(s.totalTokens.tokenAbbreviated)\t\(s.projectName)\t\(s.model ?? "?")\t\(s.title.prefix(50))")
        }
    }

    let predictor = TokenPredictor(historical: summaries)
    let probe = summaries.filter { $0.totalTokens > 10_000 }.prefix(3)
    print("\n预测抽样（假设这些会话进行到一半）:")
    for s in probe {
        let halfway = SessionSummary(
            agent: s.agent, sessionId: s.sessionId, filePath: s.filePath + ".probe",
            projectName: s.projectName, cwd: s.cwd, title: s.title, model: s.model,
            firstTimestamp: s.firstTimestamp, lastTimestamp: s.lastTimestamp,
            inputTokens: s.inputTokens / 2, outputTokens: s.outputTokens / 2,
            cacheReadTokens: s.cacheReadTokens / 2, cacheCreationTokens: s.cacheCreationTokens / 2,
            totalTokens: s.totalTokens / 2, messageCount: s.messageCount / 2,
            contextTokens: nil, contextWindow: nil,
            modelUsage: nil, recordedCostUSD: nil,
            fileSize: s.fileSize, fileMtime: s.fileMtime
        )
        if let p = predictor.predict(for: halfway) {
            print("  当前 \(halfway.totalTokens.tokenAbbreviated) → 预测 P50 \(p.p50.tokenAbbreviated) / P90 \(p.p90.tokenAbbreviated) (n=\(p.sampleCount))  实际最终 \(s.totalTokens.tokenAbbreviated)")
        }
    }
}
