import Foundation

/// USD per 1M tokens, by stream.
struct ModelPricing {
    let inputPerM: Double
    /// Cached input read (Anthropic cache_read / OpenAI cached input).
    let cachedInputPerM: Double
    /// Anthropic cache-write premiums (5m: 1.25x input, 1h: 2x input).
    /// OpenAI bills no write premium — 0.
    let cacheWrite5mPerM: Double
    let cacheWrite1hPerM: Double
    let outputPerM: Double

    /// Anthropic rate card derives every cache rate from the input rate:
    /// read 0.1x, write 1.25x (5m) / 2x (1h).
    static func anthropic(input: Double, output: Double) -> ModelPricing {
        ModelPricing(
            inputPerM: input,
            cachedInputPerM: input * 0.1,
            cacheWrite5mPerM: input * 1.25,
            cacheWrite1hPerM: input * 2,
            outputPerM: output
        )
    }

    static func openAI(input: Double, cachedInput: Double, output: Double) -> ModelPricing {
        ModelPricing(
            inputPerM: input,
            cachedInputPerM: cachedInput,
            cacheWrite5mPerM: 0,
            cacheWrite1hPerM: 0,
            outputPerM: output
        )
    }
}

/// Official API rate cards (verified 2026-07-15).
///
/// Anthropic: platform.claude.com pricing (Fable 5 $10/$50, Opus 4.5–4.8 $5/$25,
/// Sonnet 4.x $3/$15, Haiku 4.5 $1/$5; legacy Opus 4.0/4.1 $15/$75).
/// Cache: read 0.1x input, write 1.25x (5m TTL) / 2x (1h TTL).
///
/// Matching is longest-prefix on the normalized model id, so date-suffixed and
/// dotted variants ("claude-opus-4.7", "claude-haiku-4-5-20251001") resolve to
/// their family entry.
enum Pricing {
    /// (prefix, pricing) — checked longest-prefix-first after normalization.
    private static let table: [(prefix: String, pricing: ModelPricing)] = [
        // Anthropic — current generation
        ("claude-fable-5", .anthropic(input: 10, output: 50)),
        ("claude-mythos-5", .anthropic(input: 10, output: 50)),
        ("claude-opus-4-0", .anthropic(input: 15, output: 75)),
        ("claude-opus-4-1", .anthropic(input: 15, output: 75)),
        ("claude-opus-4", .anthropic(input: 5, output: 25)),   // 4.5 / 4.6 / 4.7 / 4.8
        // Sonnet 5 intro pricing $2/$10 runs through 2026-08-31, then $3/$15.
        ("claude-sonnet-5", .anthropic(input: 2, output: 10)),
        ("claude-sonnet-4", .anthropic(input: 3, output: 15)),
        ("claude-haiku-4", .anthropic(input: 1, output: 5)),
        ("claude-3-5-haiku", .anthropic(input: 0.8, output: 4)),
        ("claude-3-haiku", .anthropic(input: 0.25, output: 1.25)),

        // xAI Grok — docs.x.ai pricing (verified 2026-07-16).
        // Matching is on the normalized id (dots → dashes), longest prefix wins.
        // grok-4.5: $2 / $6 per 1M, cached input $0.50; 500k context.
        ("grok-4-5", .openAI(input: 2, cachedInput: 0.5, output: 6)),
        ("grok-4-3", .openAI(input: 1.25, cachedInput: 0.2, output: 2.5)),
        ("grok-4-20", .openAI(input: 2, cachedInput: 0.5, output: 6)),
        ("grok-4-1-fast", .openAI(input: 0.2, cachedInput: 0.05, output: 0.5)),
        ("grok-4-1", .openAI(input: 0.2, cachedInput: 0.05, output: 0.5)),
        ("grok-4", .openAI(input: 3, cachedInput: 0.75, output: 15)),
        ("grok-3", .openAI(input: 3, cachedInput: 0.75, output: 15)),
        ("grok-2", .openAI(input: 2, cachedInput: 0.5, output: 10)),
        ("grok-", .openAI(input: 2, cachedInput: 0.5, output: 6)), // family fallback

        // OpenAI — see OpenAIPricing.swift (generated from research pass).
    ] + OpenAIPricing.table

    /// Normalizes "claude-opus-4.7" -> "claude-opus-4-7" etc.
    private static func normalize(_ model: String) -> String {
        model.lowercased().replacingOccurrences(of: ".", with: "-")
    }

    static func pricing(for model: String) -> ModelPricing? {
        let m = normalize(model)
        var best: (Int, ModelPricing)?
        for (prefix, p) in table where m.hasPrefix(normalize(prefix)) {
            if best == nil || prefix.count > best!.0 {
                best = (prefix.count, p)
            }
        }
        return best?.1
    }

    /// Cost in USD for one model's token buckets; nil when the model is unknown.
    static func cost(model: String, tokens: ModelTokens) -> Double? {
        guard let p = pricing(for: model) else { return nil }
        return (Double(tokens.input) * p.inputPerM
            + Double(tokens.cacheRead) * p.cachedInputPerM
            + Double(tokens.cacheWrite5m) * p.cacheWrite5mPerM
            + Double(tokens.cacheWrite1h) * p.cacheWrite1hPerM
            + Double(tokens.output) * p.outputPerM) / 1_000_000
    }

    /// Session cost: the source's own record when it has one (opencode),
    /// otherwise per-model usage x rate card. Unknown-model buckets are
    /// skipped and reported via `unpriced`.
    static func cost(of s: SessionSummary) -> (usd: Double, unpricedTokens: Int)? {
        if let recorded = s.recordedCostUSD { return (recorded, 0) }
        guard let usage = s.modelUsage, !usage.isEmpty else { return nil }
        var usd = 0.0
        var unpriced = 0
        for (model, tokens) in usage {
            if let c = cost(model: model, tokens: tokens) {
                usd += c
            } else {
                unpriced += tokens.input + tokens.output + tokens.cacheRead
                    + tokens.cacheWrite5m + tokens.cacheWrite1h
            }
        }
        return (usd, unpriced)
    }
}

extension Double {
    /// 0.0123 -> "$0.01", 12.34 -> "$12.34", 1234 -> "$1,234", 45678 -> "$45.7K"
    var usdAbbreviated: String {
        let v = self
        switch v {
        case 10_000...: return String(format: "$%.1fK", v / 1_000)
        case 1_000...:
            let f = NumberFormatter()
            f.numberStyle = .decimal
            f.maximumFractionDigits = 0
            return "$" + (f.string(from: NSNumber(value: v)) ?? String(format: "%.0f", v))
        case 0.005...: return String(format: "$%.2f", v)
        case 0.0001...: return String(format: "$%.3f", v)
        default: return "$0"
        }
    }
}
