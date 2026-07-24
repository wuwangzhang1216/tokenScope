# Contributing to tokenScope

**English** · [简体中文](CONTRIBUTING.zh-CN.md)

Thanks for your interest! tokenScope is a small, focused macOS app — the bar
for contributions is "keeps it fast, local, and honest about numbers".

## Setup

```bash
git clone https://github.com/wuwangzhang1216/tokenScope.git
cd tokenScope
swift build            # macOS 14+, Xcode command line tools
swift run TokenScope   # run from source
```

## Verify before you open a PR

The project ships its own verification harness — please run it:

```bash
swift build -c release
.build/release/TokenScope --benchmark        # data-layer numbers: totals per agent must be sane
TS_DEMO_DATA=1 TS_LANGUAGE=en \
  .build/release/TokenScope --render /tmp/ui-en
TS_DEMO_DATA=1 TS_LANGUAGE=zh-Hans \
  .build/release/TokenScope --render /tmp/ui-zh
```

The two render commands above use deterministic synthetic data and are safe for
public UI review. Without `TS_DEMO_DATA=1`, benchmark and render commands can
read your real local sessions; their output may contain project names, session
titles, costs, or prompt content. Review and redact everything before attaching
it to a public issue or PR. Prefer a minimal synthetic schema sample for parser
bugs and use `--demo` for public recordings.

If you touched parsing, state which fixture or real-world schema case you
tested against (Codex fork/resume carry-over and Claude sub-agent files are
the two classic traps — see the README's “Implementation notes” section).

## Ground rules

- **Local-only, forever.** No network calls, no telemetry, no exceptions.
- **Never blur facts and estimates.** Costs use the rate cards in
  `Sources/TokenScope/Prediction/*Pricing.swift`, with the source, verification
  date, and limitations documented in code. Unknown models should show "—" by
  default; any deliberate approximation must be explicitly named and justified
  in both code and UI.
- **Match the design system.** Colors go through `Surface`/`BrandColor`,
  motion through `Motion`, control heights through `Metrics` (`Views/Glass.swift`).
- **Keep both languages complete.** English is the product default. Add or
  update every user-facing string in both
  `Resources/en.lproj/Localizable.strings` and
  `Resources/zh-Hans.lproj/Localizable.strings`, then inspect both synthetic
  renders above. Do not localize stored session data or parser output.
- Keep PRs small and single-purpose; describe what you verified, not just what
  you changed.

## Reporting bugs

Open an issue with: macOS version, which agent's sessions trigger it, and if
possible a *redacted* transcript snippet (strip real project names/paths —
these files contain your prompts).
