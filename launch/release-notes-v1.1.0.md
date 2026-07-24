# tokenScope v1.1.0 — A clearer view of every token

v1.1.0 is a complete interface, localization, and distribution release for tokenScope.

## What’s new

- A redesigned native interface with purpose-built semantic surfaces for light and dark appearances.
- Clearer hierarchy and interaction across Monitor, Stats, History, session details, and Settings.
- English is now the first-run default.
- Instant switching between English and Simplified Chinese.
- Persistent System, Light, and Dark appearance controls.
- Localized dates, charts, empty states, session titles, controls, and accessibility text.
- Refined overview and detail modes, sorting, Codex squad presentation, statistics, and session search.
- Refreshed documentation, product film, screenshots, and launch materials generated from the real app UI with synthetic data.

tokenScope remains local-first: it does not proxy model traffic, require API keys or accounts, send telemetry, or make runtime network requests. Supported agent stores remain read-only; the app writes only its own local summary cache.

## Download

Requires macOS 14 or later.

- **DMG — recommended:** `TokenScope-v1.1.0-macos-universal.dmg`
- **ZIP — portable:** `TokenScope-v1.1.0-macos-universal.zip`
- **Checksums:** `SHA256SUMS.txt`

Both application packages contain a Universal binary for Apple Silicon and Intel Macs and are signed with an Apple Developer ID certificate.

## Verify the download

Place the downloaded artifacts and `SHA256SUMS.txt` in the same directory, then run:

```bash
shasum -a 256 -c SHA256SUMS.txt
```

After installing the app, verify its signature with:

```bash
codesign --verify --deep --strict --verbose=2 /Applications/TokenScope.app
```

## Known limitation

This release is Developer ID signed but has not yet been notarized by Apple. macOS may require explicit approval on first launch: in Finder, right-click `TokenScope.app` and choose **Open**. There is not yet an automatic update channel.

tokenScope is open source under the MIT License. Bug reports, parser improvements, accessibility work, new local-source adapters, and other contributions are welcome.
