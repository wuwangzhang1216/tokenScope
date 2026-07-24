# tokenScope launch film

The 45-second master animates deterministic source frames rendered from the
real SwiftUI interface with a Remotion motion-graphics layer. All product data
is fabricated by `DemoFixture.swift`; no real sessions are read or shown.

## Render

From the repository root:

```bash
cd promo
npm ci
npm run render
npm run still
npm run derivatives
```

The final 1920×1080, 60fps master is written to
`demo/tokenScope-promo.mp4`. `npm run preview` opens the editable timeline,
`npm run still` exports the final title card, and `npm run derivatives`
generates the 12-second README MP4, optimized GIF, and QA contact sheet.

Before preview or rendering, the staging script copies the latest English
Monitor, prediction, Squad, Stats, History, and Settings renders, plus the real
brand assets, bundled Inter font, and generated soundtrack into the private
`promo/public` directory. The film never depends on screen-recording timing and
does not expose the rest of the repository.

The soundtrack is synthesized locally from code and contains no third-party
music or samples. English accessibility captions live at
`promo/subtitles/tokenScope-en.srt`.
