# tokenScope — Product Hunt Launch Kit

> Status: launch package complete, but **not schedule-ready**. The genuine English product UI and English repository entry point are complete; clean-Mac release verification, Maker identity, a tested YouTube URL, the primary URL decision, and repository readiness remain launch gates.
>
> Audience: Product Hunt makers, launch operators, press/community partners, and contributors.

## 1. Launch positioning

### Core position

**Category:** local-first observability for AI coding agents.

**Primary promise:** understand token use across supported coding agents from one native macOS menu bar app.

**Why it is different:**

1. **Unified without becoming a gateway.** tokenScope reads existing local agent stores outside the request path. It does not proxy model traffic.
2. **Built for work in progress.** It shows cumulative token use, recent burn rate, trends, context where supported, and Codex parent/subagent groups.
3. **History-aware.** Final-token estimates use recent local sessions not currently classified as active, with explicit limits and sparse-sample extrapolation.
4. **Useful after the task ends.** Users can compare usage by agent and model, inspect trends, and search history by project or session title.
5. **Inspectable by default.** Native SwiftUI, local-only runtime, no telemetry, and MIT licensed.

### Message hierarchy

1. **Hero:** See every token.
2. **Category line:** Local-first token observability for AI coding agents.
3. **Proof:** Claude Code, Codex, opencode, and Grok Build/CLI in one menu bar view.
4. **Trust:** No proxy, API keys, telemetry, cloud sync, or runtime network requests.
5. **Depth:** local-history estimates, Codex Squad grouping, model breakdowns, trends, and searchable history.
6. **Invitation:** open source under MIT; contributors welcome.

### Claims to avoid

- Do not say “first,” “only,” “perfect,” “fully real-time,” or “supports every agent.”
- Do not describe P50/P90 as calibrated probabilities, budgets, quotas, or guarantees.
- Do not call API-price-equivalent estimates an actual bill.
- Do not imply every source exposes context or reliable process state.
- Do not say “zero writes”: tokenScope writes a local summary cache while keeping original agent stores read-only.

## 2. Product Hunt submission fields

### Submission fields and launch metadata

| Field | Class | Proposed value | Status |
|---|---|---|---|
| Product name | Required | `tokenScope` | Final |
| Tagline | Required | `Track token use across AI coding agents on your Mac` | Final candidate |
| Tagline count | Internal check | `51 / 60` characters | Verified |
| Primary URL | Required | `https://github.com/wuwangzhang1216/tokenScope` | Provisional until landing-page decision |
| Description | Required | Use the 256-character version below by default; use the 472-character version only when the live composer exposes the current 500-character limit | Verified against both published limits |
| Launch tags | Required | Use the three recommendations below, subject to the live composer | Verify in composer |
| Thumbnail | Required | `assets/thumbnail-240.png` | Ready |
| Gallery | Required for gallery display | Upload at least two; the prepared sequence contains eight | Ready; genuine English light/dark renders with synthetic data |
| Makers | Required for maker attribution | `[TBD: add every real maker’s personal Product Hunt account]` | Owner input |
| Download URL | Optional additional link | `https://github.com/wuwangzhang1216/tokenScope/releases/latest` | Clean-Mac test required |
| X account | Optional | `[TBD]` | Owner input |
| YouTube URL | Optional | `[TBD: full public or unlisted youtube.com URL; never private]` | Owner input |
| Pricing | Launch metadata | `Free` | Final |
| Status | Launch metadata | `Available` only after clean-Mac release verification | Blocked |
| Platform | Internal/public metadata | `macOS 14+` | Final |
| License | Internal/public metadata | `MIT` | Final |
| Launch date | Scheduling decision | `[TBD]` | Owner input |

Recommended tagline:

> Track token use across AI coding agents on your Mac

Recommended description — **472 / 500 characters**:

> tokenScope is a native macOS menu bar app for understanding token use across Claude Code, Codex, opencode, and Grok Build/CLI. See active tasks, recent burn rate, context usage where supported, history-based final-token estimates, model breakdowns, trends, and session history searchable by project or title. It reads existing local session data without proxying model traffic, API keys, accounts, telemetry, cloud sync, or runtime network requests. Open source under MIT.

The current Launch Guide allows 500 characters, while the Help Center submission guide still states 260. Use this **256 / 260-character version as the safe default** and follow the limit shown by the live composer on launch day:

> tokenScope is a local-first macOS menu bar app for Claude Code, Codex, opencode, and Grok. Track token use, recent pace, supported context, model trends, history-based final-token estimates, and local sessions—without API keys, network calls, or telemetry.

Recommended launch tags, subject to the labels available in the Product Hunt composer:

1. `AI Coding Agents`
2. `Developer Tools`
3. `Mac` or `Open Source` — choose the stronger exact label exposed by the live composer.

### Alternative taglines

| Copy | Count | Use |
|---|---:|---|
| `Track token use across AI coding agents on your Mac` | 51 | Recommended: clearest task, audience, and platform |
| `Local-first token observability for AI coding agents` | 52 | Strong category and privacy posture; more technical |
| `A local token dashboard for AI coding agents` | 44 | Simpler and less technical |
| `See every token your coding agents use` | 38 | More emotional, but broader than current source coverage |
| `Track Claude Code, Codex, opencode and Grok locally` | 51 | Most concrete; weaker category ownership |

### Shoutouts

Verify each product exists in the live Product Hunt composer before adding it:

- `SwiftUI` — product framework.
- `GitHub` — source, issues, and releases.
- `Remotion` — reproducible launch film.

Do not add a shoutout merely for visibility; each one should be genuinely part of the build or launch workflow.

## 3. Gallery order and captions

Upload the images in this exact order. Every image is `1270 × 760`.

| Order | File | Narrative job | Suggested accessible alt text |
|---:|---|---|---|
| 1 | `assets/gallery-01-hero.png` | Brand idea and product category | Split light-and-dark tokenScope cover showing genuine Monitor interfaces beside the message “See every token.” |
| 2 | `assets/gallery-02-live.png` | Near-real-time monitoring | tokenScope monitoring active AI coding tasks with cumulative tokens, burn rate, trends, and context where supported. |
| 3 | `assets/gallery-03-predict.png` | Local-history estimates | tokenScope showing locally estimated P50 and P90 session totals, plus an ETA calculated from the current burn rate toward P50. |
| 4 | `assets/gallery-04-squad.png` | Codex differentiation | tokenScope grouping a Codex parent task and detected subagents while retaining member-level token flow. |
| 5 | `assets/gallery-05-stats.png` | Agent/model comparison | tokenScope 7- or 30-day statistics with usage by coding agent and model plus API-equivalent cost estimates. |
| 6 | `assets/gallery-06-history.png` | Searchable local history | tokenScope session history and search field for finding work by project or session title. |
| 7 | `assets/gallery-07-appearance.png` | Native appearance and localization | tokenScope Settings showing System, Light, and Dark appearance choices plus English and Simplified Chinese. |
| 8 | `assets/gallery-08-local-first.png` | Privacy and trust close | Four supported local agent sources converging into tokenScope with no proxy, API keys, telemetry, cloud sync, or runtime network requests. |

Thumbnail:

- `assets/thumbnail-240.png`
- `240 × 240`
- Static PNG, well below the Product Hunt `3 MB` limit.
- No text, so the mark remains legible at small sizes.

Additional distribution assets:

- `assets/poster-1920x1080.png` — launch poster and event/community header.
- `assets/poster-1080x1350.png` — portrait social poster.
- `assets/social-card-1200x630.png` — LinkedIn, X, GitHub/social preview.
- `assets/youtube-thumbnail-1280x720.png` — launch film thumbnail.

The four assets above use the “Semantic Observatory” art direction and the line “See every token.” Each format has its own composition rather than scaling one master layout.

All interface captures use synthetic demo data. The app defaults to English, supports both English and Simplified Chinese, and offers System, Light, and Dark appearance choices from Settings. The completed gallery uses genuine English-localized light and dark renders. The campaign embeds those renders directly without recreating product text or values.

## 4. Launch film package

Use the existing 45-second master:

- Video master: `../../demo/tokenScope-promo.mp4`
- Poster reference: `../../demo/tokenScope-promo-poster.png`
- YouTube thumbnail: `assets/youtube-thumbnail-1280x720.png`

### YouTube title

> tokenScope — Local-first token observability for AI coding agents

### YouTube description

> See token use across Claude Code, Codex, opencode, and Grok Build/CLI from one native macOS menu bar app.
> Download: https://github.com/wuwangzhang1216/tokenScope/releases/latest
>
> tokenScope shows active tasks, recent token burn, context where supported, history-based final-token estimates, Codex parent/subagent groups, model-level breakdowns, trends, and searchable session history.
>
> It does not proxy model traffic or require API keys, accounts, telemetry, cloud sync, or runtime network requests. Original agent stores stay read-only; a local summary cache keeps startup fast.
>
> Open source under MIT.
>
> Source and contributions: https://github.com/wuwangzhang1216/tokenScope
>
> macOS 14+
> Demo projects, sessions, and numbers are synthetic.

### Publish settings

- Visibility: `Public` or `Unlisted`, never `Private`.
- URL: use the full `https://www.youtube.com/watch?v=...` form in Product Hunt.
- Enable embedding.
- Upload an English `.srt` subtitle track and review its timing manually.
- Add the GitHub release link in the first two visible lines of the description.
- Test playback while logged out and in a private browser window.

## 5. Maker first comment — human-authored worksheet

Product Hunt’s commenting rules require authentic, human-written comments. **Do not paste AI-generated launch copy as the maker comment.** Use this worksheet to write it personally before launch.

### Required structure

1. **The real trigger:** one specific moment when you could not understand token use across multiple agents.
2. **The problem:** local session data existed, but each tool stored it differently and provider dashboards did not map cleanly to local work.
3. **What shipped:** name the four sources and the two or three capabilities you personally care about most.
4. **Why local-first matters to you:** explain the privacy or workflow principle in your own words.
5. **Limits you chose to state openly:** source-dependent refresh, empirical predictions, and API-equivalent—not billed—costs.
6. **One concrete question:** ask which local source should be supported next, or which uncertainty explanation would make predictions clearer.

### Sentence starters — rewrite every line

- “I started tokenScope after…”
- “The moment that made the problem obvious was…”
- “I wanted observability without putting another service in the model traffic path, so…”
- “The most useful part in my own workflow has been…”
- “Two limits I want to be transparent about are…”
- “I would especially value feedback on…”

### Verified fact bank

- Native macOS menu bar app; macOS 14+.
- Supports Claude Code, Codex, opencode, and Grok Build/CLI at their standard local paths.
- No runtime network requests, model-traffic proxy, API keys, telemetry, account, or cloud sync.
- Original source files remain read-only; tokenScope writes a local summary cache.
- Predictions use recent local sessions not currently classified as active and are estimates, not guarantees.
- Cost figures are API-price-equivalent estimates, not actual subscription bills.
- MIT licensed; contributions are welcome.

## 6. Product Hunt FAQ

### What is tokenScope?

tokenScope is a native macOS menu bar app that unifies local token usage from supported AI coding agents. It provides source-dependent near-real-time monitoring, historical statistics, empirical usage estimates, and session lookup.

### Which agents does it support?

Claude Code, Codex, opencode, and Grok Build/CLI at their standard local data paths. Custom paths and other agents are not supported yet.

### Does my data leave my Mac?

No. The app has no runtime network requests, telemetry, cloud account, or upload path. It reads local agent data and stores its own summary cache in macOS Application Support.

### Does it require an API key or account?

No. tokenScope does not call model APIs or sit between an agent and its provider. It reads records the supported tools have already written locally.

### Is monitoring truly real time?

It is source-dependent near-real-time monitoring. File-backed changes usually reach the app quickly; some sources refresh on an interval, and some active-state detection uses a recent-update heuristic.

### How do predictions work?

tokenScope uses recent local sessions stored on the Mac that are not currently classified as active. That pool can include paused, abandoned, or later-resumed work. It prefers project-specific history when enough samples exist, otherwise uses same-agent history, and estimates where tasks that reached the current token level eventually stopped. P50 and P90 are empirical when samples are sufficient; sparse samples use a documented extrapolation. Neither is a guarantee.

### Are displayed costs my actual bill?

No. They are API-price-equivalent estimates. Source-recorded cost is used when available; otherwise token buckets are multiplied by an embedded price table. Subscription billing, unknown models, and long-context surcharges can make the displayed value differ from actual spend or cover only part of it.

### Does tokenScope read prompts?

The initial scan reads local session data to extract usage, timestamps, models, project information, and a session title. A bounded transcript view is built only when a session is opened. Search matches project names and session titles, not full transcript text. Original agent stores remain read-only.

### What are the installation requirements?

The app requires macOS 14 or later. Download the [v1.1.0 Universal DMG](https://github.com/wuwangzhang1216/tokenScope/releases/download/v1.1.0/TokenScope-v1.1.0-macos-universal.dmg), open it, and drag `TokenScope.app` into Applications. The same release includes a portable Universal zip and SHA-256 checksums, and supports Apple Silicon plus Intel Macs. The artifacts are Developer ID signed but not yet Apple notarized; if Gatekeeper blocks first launch, right-click the app in Finder and choose **Open**.

### Is the interface available in English?

Yes. The app defaults to English, and users can switch between English and Simplified Chinese in Settings. The same screen also offers System, Light, and Dark appearance choices. Product Hunt captures were generated from deterministic synthetic fixtures through the same localized app UI, without post-production translation of the product chrome.

### What is stored in the local cache, and how do I remove it?

The local summary cache can contain file paths, project names, session titles, models, and usage statistics, but not the full transcript. Quit tokenScope and delete `~/Library/Application Support/TokenScope/summary-cache-v4.json`; the app will rebuild it from the original read-only sources on the next launch. Delete the `TokenScope` Application Support directory as part of a full uninstall.

### Is it open source?

Yes. tokenScope is MIT licensed. Contributions are welcome for parser correctness, source adapters, schema changes, price maintenance, performance, accessibility, and UI improvements. Public reports must redact private paths, project names, and transcript content.

## 7. Social and community copy

Every message asks people to **try the product and leave feedback**. Never ask for an upvote.

### X — coming soon

`180 / 280` characters:

> I wanted one answer to a simple question: where are my coding-agent tokens going right now? tokenScope launches soon — local-first, native macOS, and open source. [COMING_SOON_URL]

### X — launch day

`257 / 280` characters:

> tokenScope is live: a local-first macOS menu bar app for understanding token use across Claude Code, Codex, opencode, and Grok. No proxy, API keys, telemetry, or cloud sync. Open source under MIT. Try it and tell us what source we should support next: [URL]

### LinkedIn — launch day

> Today we’re launching tokenScope: a local-first macOS menu bar app for understanding token use across Claude Code, Codex, opencode, and Grok Build/CLI.
>
> It brings active tasks, recent token burn, context where supported, history-based final-token estimates, Codex parent/subagent groups, model breakdowns, trends, and searchable session history into one native view.
>
> The architecture is intentionally outside the model traffic path: no proxy, API keys, account, telemetry, cloud sync, or runtime network requests. Original agent stores remain read-only.
>
> tokenScope is open source under MIT. We would value hands-on feedback—especially about parser edge cases, the next local agent source to support, and how the UI should communicate prediction uncertainty.
>
> Try it and join the discussion: [PRODUCT_HUNT_URL]
> Source: https://github.com/wuwangzhang1216/tokenScope

### Email to existing users or collaborators

**Subject:** tokenScope is launching — we’d value your feedback

> Hi [name],
>
> tokenScope is now on Product Hunt. It is a local-first macOS menu bar app for understanding token use across Claude Code, Codex, opencode, and Grok Build/CLI—without proxying model traffic or requiring API keys, telemetry, or cloud sync.
>
> If this overlaps with your workflow, would you try the release and leave an honest comment about what works, what is unclear, or which local source should come next?
>
> Product Hunt: [URL]
> GitHub: https://github.com/wuwangzhang1216/tokenScope
>
> Thank you,
> [name]

### One-to-one message

> I’m launching tokenScope, a local-first macOS token monitor for four AI coding agents. If it fits your workflow, I’d value a real test and honest feedback on the Product Hunt discussion: [URL]. No pressure if it is not relevant.

### Community post

Use only in communities where the maker is already an active participant.

> I built tokenScope because local coding-agent usage was split across several formats and difficult to understand while work was still running. It now supports Claude Code, Codex, opencode, and Grok Build/CLI from one native macOS menu bar view.
>
> The runtime is local-only: no model-traffic proxy, API keys, telemetry, account, cloud sync, or network requests. Predictions come from local history, and cost figures are explicitly API-equivalent estimates.
>
> The project is MIT licensed. I’d appreciate technical feedback on parser correctness, source support, prediction language, and accessibility: https://github.com/wuwangzhang1216/tokenScope
>
> Product Hunt discussion: [PRODUCT_HUNT_URL]

## 8. Press and partner copy

### Short descriptor

> A local-first macOS token observability app for supported AI coding agents.

### One-sentence boilerplate

> tokenScope brings local token monitoring, historical estimates, model breakdowns, Codex Squad grouping, and searchable session history into one native macOS menu bar app.

### Long boilerplate

> tokenScope is an open-source macOS menu bar app for understanding token use across Claude Code, Codex, opencode, and Grok Build/CLI. It combines source-dependent near-real-time monitoring, recent burn rate, context where supported, history-based final-token estimates, Codex parent/subagent grouping, model breakdowns, trends, and searchable session history. It runs outside the model traffic path with no API keys, account, telemetry, cloud sync, or runtime network requests. Original agent stores remain read-only.

### Media details

- Product: `tokenScope`
- Website/source: `https://github.com/wuwangzhang1216/tokenScope`
- Download: `https://github.com/wuwangzhang1216/tokenScope/releases/latest`
- License: `MIT`
- Platform: `macOS 14+`
- Maker name: `[TBD]`
- Contact email: `[TBD]`
- X: `[TBD]`
- Product Hunt URL: `[TBD]`

## 9. Launch operations: T−14 to T+7

| Timing | Owner-ready action |
|---|---|
| T−14 | Confirm the personal Maker account is at least one week old and has a real name, photo, bio, and non-brand username. Set launch goals and a date when the team can answer comments. |
| T−13 to T−11 | Verify the public release on clean macOS 14+ machines. Test first launch, menu bar appearance, four supported sources, privacy claims, and uninstall/cache guidance. |
| T−10 | Create the Product Hunt draft. Add English listing copy, primary URL, direct download, FAQ, Makers, and support contact. |
| T−9 to T−8 | Upload the thumbnail and gallery in order. Upload the film to YouTube, enable embedding, add reviewed captions, and test it logged out. |
| T−7 | Schedule the launch within Product Hunt’s 30-day window. If sharing the scheduled page for review, deliberately choose its visibility. |
| T−6 to T−4 | Share a restrained preview through existing channels. Invite relevant people to test and give feedback; never ask for votes. |
| T−3 | Prepare a human response owner for installation, privacy/security, parsing, estimates, pricing, and feature requests. Create a redaction-safe GitHub issue path. |
| T−2 | Run a full rehearsal: every link, character count, asset order, Maker identity, release download, YouTube embed, and social preview. Finish the human-written Maker comment and enter it in the draft so it launches with the page. Record baseline stars, downloads, issues, and PRs. |
| T−1 | Freeze copy and visuals. Confirm there is no real project, path, prompt, transcript, or database content in public material. |
| T0 00:01 PT | Verify the page and pre-entered human Maker comment are live, share the direct link through owned channels, and respond manually to substantive feedback. |
| T+1 | Fix launch-critical problems, publish a release note, and close the loop in the original discussion. |
| T+2 to T+3 | Sort feedback into bugs, source/schema issues, UX, agent support, privacy, and documentation; create public GitHub issues where safe. |
| T+4 to T+7 | Publish a transparent recap and shipped fixes. Continue answering late comments and convert validated requests into a 30-day contribution roadmap. |

Product Hunt starts each launch day at `00:01 Pacific Time`; in Toronto that is normally `03:01` local time. Product Hunt does not identify a universal best weekday—choose a day when the product and response team are ready.

## 10. Launch-day response policy

- Every substantive Product Hunt comment gets a human response from a Maker.
- Target 30–60 minutes for the first six hours, 90% within two hours, and all within 24 hours.
- A privacy or data-handling concern gets immediate acknowledgement and a move to a safe reporting channel; never request a public transcript or database.
- For installation problems, give the shortest reproducible path, create an issue, and return to the original comment after the fix.
- For feature requests, state current support and avoid promises without an agreed schedule.
- Do not auto-reply, paste repetitive thank-you templates, or use another launch’s comments to promote tokenScope.

### Response fact sheet

Use these facts when writing individual replies:

| Topic | Safe, accurate response |
|---|---|
| Privacy | Runtime is local-only; no network requests, telemetry, account, API keys, or model-traffic proxy. |
| Writes | Original agent sources remain read-only; tokenScope writes an invalidatable local summary cache. |
| Prediction | Based on recent local sessions not currently classified as active; empirical when samples are sufficient, extrapolated when sparse; never a guarantee. |
| Cost | API-price-equivalent estimate, not an invoice or subscription bill. |
| Activity | Source-dependent; some sources expose stronger activity signals than others. |
| Search | Project and session-title search, not full-transcript search. |
| Platform | macOS 14+ only at launch. |
| Contributions | MIT licensed; parser, source, accessibility, performance, and documentation contributions are welcome. |

## 11. Success metrics

Measure product outcomes, not only rank:

- `0` broken public download links.
- `0` exposures of real session data.
- `0` Product Hunt policy violations.
- `≥ 50` release downloads by T+7.
- `≥ 15` substantive Product Hunt discussion threads.
- `≥ 5` actionable bug or feature reports.
- `≥ 25` new GitHub stars.
- `≥ 1` first-time external contributor issue or PR.
- `≥ 90%` of substantive comments answered within two hours; all within 24 hours.
- Product of the Day Top 10 is a stretch outcome, not a reason to solicit votes.

Because tokenScope has no runtime telemetry, do not equate downloads with installs or active users.

## 12. Launch blockers and owner decisions

Completed launch prerequisites:

- **English product UI:** the app defaults to English and supports runtime switching between English and Simplified Chinese in Settings.
- **Appearance controls:** the app follows macOS by default and supports persistent System, Light, and Dark choices in Settings.
- **English repository entry point:** `README.md` provides the English product explanation, demo path, and contribution invitation; `README.zh-CN.md` provides Simplified Chinese.
- **English capture pipeline:** deterministic synthetic app renders and the complete gallery were regenerated from the genuine English UI.
- **Contribution intake:** structured issue forms, a pull-request checklist, `SECURITY.md`, and a macOS release-build CI workflow are included.

These are the remaining gates before a launch date should be locked:

1. **Release trust:** verify the Developer ID signature, both architectures, checksums, and clean-Mac installation. Apple notarization is still pending, so retain the exact Gatekeeper first-open flow.
2. **YouTube:** upload the 45-second film and replace `[TBD]` with a tested full URL.
3. **Maker identity:** add the real personal Product Hunt account(s), X account, name, portrait, and contact email.
4. **Primary URL:** decide whether Product Hunt points to GitHub or to a dedicated English landing page.
5. **Repository readiness:** commit and push `README.md`, `README.zh-CN.md`, the film, poster, refreshed gallery, and launch kit; verify them in a logged-out browser.
6. **Copy consistency:** public installation guidance must match the actual release artifact and signing state.

## 13. Policy guardrails

Never:

- Ask for, incentivize, purchase, trade, or coordinate upvotes.
- Mass-message Product Hunt users or use bots, fake accounts, company accounts, or launch-voting services.
- Scrape contact lists or send cold bulk email/DM; email only existing subscribers, users, collaborators, or people with a real relationship to the maker.
- Pay for a Hunter. Product Hunt gives no ranking advantage to external Hunters, and paid hunting is not an acceptable launch tactic.
- Offer discounts, gifts, giveaways, or free work in exchange for a vote.
- Post AI-generated Product Hunt comments or automate Maker replies.
- Promote tokenScope in another product’s launch comments.
- Upload real project names, paths, prompts, transcripts, databases, or unredacted diagnostics.
- Mislabel points, downloads, API-equivalent cost, or inferred activity as users, installs, bills, or definitive process state.
- Pressure Product Hunt staff for featuring.
- Use shortened or UTM-decorated links as the Product Hunt primary URL; submit the canonical product URL.

Allowed:

- Share the direct launch link organically through channels where the maker already participates.
- Ask relevant people to try the product and leave honest feedback or a substantive comment.
- Answer questions, publish fixes, and transparently discuss limitations.

## 14. Relaunch policy

Plan this launch as a durable release:

- The same product or company should normally wait at least six months before relaunching.
- A relaunch must represent a substantial new function, use case, or product evolution; routine UI or pricing changes usually do not qualify.
- The interval also applies when the same root domain is reused.
- If a relaunch is needed inside six months, submit a relaunch request and wait for Product Hunt’s decision before scheduling.

## 15. Official Product Hunt references

- [Product Hunt Launch Guide](https://www.producthunt.com/launch)
- [Preparing for Launch](https://www.producthunt.com/launch/preparing-for-launch)
- [How to post a product](https://help.producthunt.com/en/articles/479557-how-to-post-a-product)
- [How to schedule a post](https://help.producthunt.com/en/articles/2724119-how-to-schedule-a-post)
- [How to share a scheduled launch](https://help.producthunt.com/en/articles/15706445-how-to-share-a-scheduled-launch)
- [Personal account vs. company account](https://help.producthunt.com/en/articles/771527-personal-account-vs-company-account)
- [How to share a post](https://help.producthunt.com/en/articles/2690626-how-do-i-share-my-post)
- [Can I ask people to upvote?](https://help.producthunt.com/en/articles/484935-can-i-ask-my-community-friends-family-to-upvote-a-product)
- [Commenting guidelines](https://help.producthunt.com/en/articles/10030102-commenting-guidelines)
- [Featuring guidelines](https://help.producthunt.com/en/articles/9883485-product-hunt-featuring-guidelines)
- [Relaunch rules](https://help.producthunt.com/en/articles/484934-can-i-relaunch-my-product)
