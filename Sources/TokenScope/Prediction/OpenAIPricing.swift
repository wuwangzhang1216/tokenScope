import Foundation

/// OpenAI rate card for the models observed in local Codex data.
///
/// Verified 2026-07-15 against https://developers.openai.com/api/docs/pricing
/// (the page platform.openai.com/docs/pricing redirects to), cross-checked with
/// the Codex plan-credit rate card (credits x $0.04 reproduces the same rates).
/// Cached-input read = 10% of input across the family. GPT-5.6 tiers
/// (Sol/Terra/Luna = flagship/balanced/fast) are separately billed models; the
/// bare "gpt-5.6" alias routes to — and bills as — Sol.
///
/// Known approximations:
/// - gpt-5.3-codex-spark is a ChatGPT Pro research preview with NO API price;
///   it is priced here at sibling gpt-5.3-codex rates as an estimate.
/// - Prompts >272K input bill a long-context surcharge (2x in / 1.5x out) that
///   per-session aggregates cannot reconstruct — costs are lower bounds there.
/// - Sessions run via a ChatGPT plan consume plan credits, not dollars; all
///   figures are API-equivalent, which is what the UI labels them as.
enum OpenAIPricing {
    static let table: [(prefix: String, pricing: ModelPricing)] = [
        ("gpt-5-6-sol", .openAI(input: 5, cachedInput: 0.5, output: 30)),
        ("gpt-5-6-terra", .openAI(input: 2.5, cachedInput: 0.25, output: 15)),
        ("gpt-5-6-luna", .openAI(input: 1, cachedInput: 0.1, output: 6)),
        ("gpt-5-6", .openAI(input: 5, cachedInput: 0.5, output: 30)), // alias -> Sol
        ("gpt-5-5-pro", .openAI(input: 30, cachedInput: 30, output: 180)), // no cached rate listed
        ("gpt-5-5", .openAI(input: 5, cachedInput: 0.5, output: 30)),
        ("gpt-5-4-mini", .openAI(input: 0.75, cachedInput: 0.075, output: 4.5)),
        ("gpt-5-4-nano", .openAI(input: 0.2, cachedInput: 0.02, output: 1.25)),
        ("gpt-5-4", .openAI(input: 2.5, cachedInput: 0.25, output: 15)),
        ("gpt-5-3-codex", .openAI(input: 1.75, cachedInput: 0.175, output: 14)), // covers -spark (estimate)
    ]
}
