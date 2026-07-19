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
.build/release/TokenScope --render /tmp/ui   # renders all three tabs to PNG — eyeball them
```

If you touched parsing, state which fixture or real-world schema case you
tested against (Codex fork/resume carry-over and Claude sub-agent files are
the two classic traps — see the README's "Implementation notes" section).

## Ground rules

- **Local-only, forever.** No network calls, no telemetry, no exceptions.
- **Never invent numbers.** Costs are computed from the official rate cards in
  `Sources/TokenScope/Prediction/*Pricing.swift` with the verification date in
  the comment. If a model has no official API price, show "—", don't guess.
- **Match the design system.** Colors go through `Surface`/`BrandColor`,
  motion through `Motion`, control heights through `Metrics` (`Views/Glass.swift`).
- Keep PRs small and single-purpose; describe what you verified, not just what
  you changed.

## Reporting bugs

Open an issue with: macOS version, which agent's sessions trigger it, and if
possible a *redacted* transcript snippet (strip real project names/paths —
these files contain your prompts).
