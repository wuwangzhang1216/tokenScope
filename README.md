<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/tokenScope-icon-reverse.svg">
    <img src="assets/brand/tokenScope-icon-primary.svg" width="80" alt="tokenScope" />
  </picture>
</p>

<h1 align="center">tokenScope</h1>
<p align="center"><em>See every token.</em></p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg" alt="macOS 14+">
  <img src="https://img.shields.io/badge/swift-6-orange.svg" alt="Swift 6">
</p>

<p align="center"><strong>English</strong> · <a href="README.zh-CN.md">简体中文</a></p>

A macOS menu bar app that tracks, monitors, and predicts token usage of local AI coding agents (Claude Code / Codex / opencode / Grok). Frosted-glass style.

![demo](demo/tokenScope-demo.gif)

▶ HD version: **[demo/tokenScope-demo.mp4](demo/tokenScope-demo.mp4)** — all data in the demo is fictional; the app itself only reads session files on your machine and makes no network access whatsoever.

| Monitor | Stats | History |
|---|---|---|
| ![monitor](docs/monitor.png) | ![stats](docs/stats.png) | ![history](docs/history.png) |

## Features

- **Full-history stats**: scans every session from Claude Code (`~/.claude/projects`), Codex (`~/.codex/sessions` + `~/.codex/archived_sessions`), opencode (`~/.local/share/opencode/opencode.db`, SQLite), and Grok (`~/.grok/sessions`), aggregating token usage (input / output / cache read / cache write) per day and per agent
- **Cost stats**: attributes the model at the **message level** (Claude sessions switch between Opus/Fable/Haiku mid-session), multiplies by the official API rate cards, with per-agent cost cards and a "by model" breakdown on the Stats tab. Rate cards live in [Pricing.swift](Sources/TokenScope/Prediction/Pricing.swift) / [OpenAIPricing.swift](Sources/TokenScope/Prediction/OpenAIPricing.swift) (verified 2026-07-16, includes xAI Grok)
- **Live monitoring**: FSEvents + incremental tail parsing — running tasks show a real-time token burn curve, rate (tokens/min), and context window usage
- **Usage prediction**: conditional quantile estimates from the empirical distribution of past sessions — "of the sessions that have burned this much so far, what was the final median / P90" — with the prediction narrowing as the task progresses
- **Session history**: a searchable session list; click through to read the full conversation

> Costs are **equivalents computed at official API prices**, not actual spend — Codex usually runs on a ChatGPT subscription (credits), Claude / Grok on subscriptions; the UI labels this as "at official API prices". opencode's SQLite database ships its own `cost` column, which is used directly when present. `gpt-5.3-codex-spark` has no official API price (ChatGPT Pro preview), so a sibling model is used as an estimate; unknown models get no cost ("—" is shown).

## Building

```bash
./scripts/make_app.sh     # produces build/TokenScope.app
open build/TokenScope.app
```

Or for development: `swift run TokenScope`. Headless verification: `--benchmark` (full-scan data check), `--render <dir>` (renders the three panels to PNG), `--opencode-check` (SQLite source check), `--grok-check` (Grok session source check), `--demo <scene>` (runs scripted demo scenes on fictional data, for recording)

## Brand

The mark (an open ring + a single token), palette, and the Inter typeface come from the tokenScope brand kit (`assets/brand/`). Inter is bundled under its own license (`Sources/TokenScope/Resources/INTER-LICENSE.txt`).

## Contributing

Issues and PRs welcome — please read [CONTRIBUTING.md](CONTRIBUTING.md) first (building, verification tools, and the "local-first, honest numbers" ground rules).

## License

[MIT](LICENSE)

## Implementation notes (hard-won traps)

- **Codex fork/resume double-counting trap**: resumed/forked rollout files inherit the parent session's cumulative `total_token_usage`; taking the last value naively double-counts hundreds of millions of tokens. This file's own usage = `last_total − first_total + first_event.last_token_usage`
- **Claude sub-agent transcripts are separate files** (`<session-uuid>/subagents/**/agent-*.jsonl`); their usage is not in the main file and must be merged into the parent session. `journal.jsonl` in the same directory is a different schema — skip it
- **Usage dedup**: a single Claude API response is split into multiple lines by content block (same `message.id`), and early lines in sub-agent files are partial streaming values — keep the last line per id
- **Running detection**: Claude uses `~/.claude/sessions/<pid>.json` + `kill -0`; Grok uses `~/.grok/active_sessions.json` + `kill -0`; Codex uses a file-mtime window
- **Grok usage source**: `turn_completed.usage` in `updates.jsonl` is the durable per-turn cumulative (`inputTokens` includes cache; subtract `cachedReadTokens` to get uncached); for an in-flight turn with no `turn_completed` yet, fill in from `shell.turn.inference_done` in `~/.grok/logs/unified.jsonl`; `_meta.totalTokens` / `signals.json` are only context occupancy
- **Performance**: session data can reach tens of GB — do a byte-level substring pre-filter before parsing, cache summaries on disk keyed by `(path, size, mtime)`, and scan incrementally after the first pass
