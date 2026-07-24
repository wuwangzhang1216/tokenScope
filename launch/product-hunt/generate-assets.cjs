const fs = require("fs");
const os = require("os");
const path = require("path");
const { execFileSync } = require("child_process");

const ROOT = path.resolve(__dirname, "../..");
const OUT = path.join(__dirname, "assets");
const SOURCE = path.join(__dirname, "source");
const FONT_ROOT =
  "/Users/wangzhangwu/openyak/backend/app/data/skills/canvas-design/canvas-fonts";

fs.mkdirSync(OUT, { recursive: true });

function pngDimensions(file) {
  const buffer = fs.readFileSync(file);
  if (buffer.toString("ascii", 1, 4) !== "PNG") {
    throw new Error(`${file}: expected a PNG output`);
  }
  return {
    width: buffer.readUInt32BE(16),
    height: buffer.readUInt32BE(20),
  };
}

// The launch system intentionally uses the same semantic surface ladder as the
// shipping app. Marketing blue is reserved for focus and live signal only.
const C = {
  lightCanvas: "#F6F6F6",
  lightSurface: "#FFFFFF",
  lightInset: "#ECECEC",
  darkCanvas: "#141414",
  darkSurface: "#181818",
  darkPanel: "#232323",
  darkControl: "#2D2D2D",
  ink: "#1A1C1F",
  white: "#FFFFFF",
  secondary: "#65686D",
  secondaryDark: "#B7B7B7",
  tertiary: "#8C8F94",
  tertiaryDark: "#858585",
  blue: "#339CFF",
  blueDark: "#83C3FF",
  blueSoft: "#E5F2FF",
  blueSoftDark: "#0D273F",
  coral: "#E88763",
  violet: "#858BFF",
  red: "#FF5A63",
};

const fonts = {
  regular: fs
    .readFileSync(path.join(FONT_ROOT, "InstrumentSans-Regular.ttf"))
    .toString("base64"),
  bold: fs
    .readFileSync(path.join(FONT_ROOT, "InstrumentSans-Bold.ttf"))
    .toString("base64"),
  mono: fs
    .readFileSync(path.join(FONT_ROOT, "DMMono-Regular.ttf"))
    .toString("base64"),
};

function dataUri(file) {
  const ext = path.extname(file).toLowerCase();
  const mime =
    ext === ".svg"
      ? "image/svg+xml"
      : ext === ".png"
        ? "image/png"
        : "application/octet-stream";
  return `data:${mime};base64,${fs.readFileSync(file).toString("base64")}`;
}

const images = {
  logoLight: dataUri(path.join(ROOT, "assets/brand/tokenScope-logo-primary.svg")),
  logoDark: dataUri(path.join(ROOT, "assets/brand/tokenScope-logo-reverse.svg")),
  iconLight: dataUri(path.join(ROOT, "assets/brand/tokenScope-icon-primary.svg")),
  iconDark: dataUri(path.join(ROOT, "assets/brand/tokenScope-icon-reverse.svg")),
  monitorLight: dataUri(path.join(SOURCE, "latest-light/tab-now.png")),
  monitorDark: dataUri(path.join(SOURCE, "latest-dark/tab-now.png")),
  detailLight: dataUri(path.join(SOURCE, "latest-detail-light/tab-now.png")),
  detailDark: dataUri(path.join(SOURCE, "latest-detail-dark/tab-now.png")),
  squadDark: dataUri(path.join(SOURCE, "latest-squad-dark/tab-now.png")),
  statsLight: dataUri(path.join(SOURCE, "latest-light/tab-stats.png")),
  statsDark: dataUri(path.join(SOURCE, "latest-dark/tab-stats.png")),
  historyLight: dataUri(path.join(SOURCE, "latest-light/tab-history.png")),
  settingsLight: dataUri(path.join(SOURCE, "latest-light/settings.png")),
  settingsDark: dataUri(path.join(SOURCE, "latest-dark/settings.png")),
};

function esc(value) {
  return String(value)
    .replaceAll("&", "&amp;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;")
    .replaceAll('"', "&quot;");
}

function svgShell(width, height, content, rasterScale = 1) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${width * rasterScale}" height="${height * rasterScale}" viewBox="0 0 ${width} ${height}">
    <defs>
      <style>
        @font-face {
          font-family: "Instrument Sans";
          src: url("data:font/ttf;base64,${fonts.regular}") format("truetype");
          font-weight: 400;
        }
        @font-face {
          font-family: "Instrument Sans";
          src: url("data:font/ttf;base64,${fonts.bold}") format("truetype");
          font-weight: 700;
        }
        @font-face {
          font-family: "DM Mono";
          src: url("data:font/ttf;base64,${fonts.mono}") format("truetype");
          font-weight: 400;
        }
        text { text-rendering: geometricPrecision; }
      </style>
      <pattern id="grid-light" width="48" height="48" patternUnits="userSpaceOnUse">
        <path d="M48 0H0V48" fill="none" stroke="${C.ink}" stroke-opacity=".035" stroke-width="1"/>
      </pattern>
      <pattern id="grid-dark" width="48" height="48" patternUnits="userSpaceOnUse">
        <path d="M48 0H0V48" fill="none" stroke="${C.white}" stroke-opacity=".038" stroke-width="1"/>
      </pattern>
      <filter id="window-shadow" x="-40%" y="-30%" width="180%" height="180%">
        <feDropShadow dx="0" dy="18" stdDeviation="22" flood-color="#000000" flood-opacity=".16"/>
      </filter>
      <filter id="window-shadow-soft" x="-40%" y="-30%" width="180%" height="180%">
        <feDropShadow dx="0" dy="12" stdDeviation="18" flood-color="#1A1C1F" flood-opacity=".10"/>
      </filter>
    </defs>
    ${content}
  </svg>`;
}

function stage(width, height, theme = "light") {
  const dark = theme === "dark";
  return `
    <rect width="${width}" height="${height}" fill="${dark ? C.darkCanvas : C.lightCanvas}"/>
    <rect width="${width}" height="${height}" fill="url(#grid-${dark ? "dark" : "light"})"/>
  `;
}

function splitStage(width, height, split = 0.5) {
  const splitX = Math.round(width * split);
  return `
    <rect width="${splitX}" height="${height}" fill="${C.lightCanvas}"/>
    <rect x="${splitX}" width="${width - splitX}" height="${height}" fill="${C.darkCanvas}"/>
    <rect width="${splitX}" height="${height}" fill="url(#grid-light)"/>
    <rect x="${splitX}" width="${width - splitX}" height="${height}" fill="url(#grid-dark)"/>
    <path d="M${splitX} 0V${height}" stroke="${C.blue}" stroke-opacity=".7" stroke-width="2"/>
  `;
}

function textLine(text, x, y, size, color, options = {}) {
  const mono = options.mono || false;
  const weight = options.weight || (mono ? 400 : 700);
  const family = mono ? "DM Mono" : "Instrument Sans";
  const anchor = options.anchor || "start";
  const spacing = options.spacing ?? (mono ? 0.8 : -1.8);
  const opacity = options.opacity ?? 1;
  return `<text x="${x}" y="${y}" font-family="${family}" font-size="${size}" font-weight="${weight}" letter-spacing="${spacing}" text-anchor="${anchor}" fill="${color}" fill-opacity="${opacity}">${esc(text)}</text>`;
}

function textBlock(lines, x, y, size, lineHeight, color, options = {}) {
  return lines
    .map((line, index) =>
      textLine(line, x, y + index * lineHeight, size, color, options),
    )
    .join("");
}

function brandMark(theme, x, y, width = 206) {
  const image = theme === "dark" ? images.logoDark : images.logoLight;
  const height = Math.round(width * (128 / 690));
  return `<image href="${image}" x="${x}" y="${y}" width="${width}" height="${height}"/>`;
}

function eyebrow(text, x, y, theme = "light") {
  return textLine(text, x, y, 12, theme === "dark" ? C.blueDark : C.blue, {
    mono: true,
    spacing: 1.5,
  });
}

function footer(width, height, index, total = 8, theme = "light") {
  const color = theme === "dark" ? C.tertiaryDark : C.tertiary;
  return `
    <path d="M58 ${height - 48}H${width - 58}" stroke="${theme === "dark" ? C.white : C.ink}" stroke-opacity=".08"/>
    ${textLine("TOKENSCOPE · LOCAL OBSERVABILITY", 58, height - 20, 10, color, {
      mono: true,
      spacing: 1,
    })}
    ${textLine(`${String(index).padStart(2, "0")} / ${String(total).padStart(2, "0")}`, width - 58, height - 20, 10, color, {
      mono: true,
      anchor: "end",
      spacing: 1,
    })}
  `;
}

function badge(text, x, y, theme = "light", width) {
  const dark = theme === "dark";
  const w = width || Math.round(text.length * 7.8 + 32);
  return `
    <rect x="${x}" y="${y}" width="${w}" height="32" rx="9"
      fill="${dark ? C.darkControl : C.lightSurface}"
      stroke="${dark ? C.white : C.ink}" stroke-opacity="${dark ? ".10" : ".08"}"/>
    ${textLine(text, x + w / 2, y + 21, 11, dark ? C.secondaryDark : C.secondary, {
      mono: true,
      anchor: "middle",
      spacing: .45,
    })}
  `;
}

function uiWindow(id, image, x, y, width, height, options = {}) {
  const radius = options.radius || 14;
  const dark = options.theme === "dark";
  const shadow = options.shadow === false
    ? ""
    : `filter="url(#${dark ? "window-shadow" : "window-shadow-soft"})"`;
  return `
    <defs>
      <clipPath id="${id}">
        <rect x="${x}" y="${y}" width="${width}" height="${height}" rx="${radius}"/>
      </clipPath>
    </defs>
    <g ${shadow}>
      <rect x="${x}" y="${y}" width="${width}" height="${height}" rx="${radius}"
        fill="${dark ? C.darkSurface : C.lightSurface}"
        stroke="${dark ? C.white : C.ink}" stroke-opacity="${dark ? ".13" : ".10"}"/>
      <image href="${image}" x="${x}" y="${y}" width="${width}" height="${height}"
        preserveAspectRatio="xMidYMid meet" clip-path="url(#${id})"/>
    </g>
  `;
}

function themeWindow(id, x, y, width, height, options = {}) {
  const radius = options.radius || 16;
  const split = x + width * (options.split || 0.5);
  return `
    <defs>
      <clipPath id="${id}-all"><rect x="${x}" y="${y}" width="${width}" height="${height}" rx="${radius}"/></clipPath>
      <clipPath id="${id}-left"><rect x="${x}" y="${y}" width="${split - x}" height="${height}"/></clipPath>
      <clipPath id="${id}-right"><rect x="${split}" y="${y}" width="${x + width - split}" height="${height}"/></clipPath>
    </defs>
    <g filter="url(#window-shadow)">
      <rect x="${x}" y="${y}" width="${width}" height="${height}" rx="${radius}" fill="${C.darkSurface}"/>
      <image href="${images.monitorLight}" x="${x}" y="${y}" width="${width}" height="${height}"
        preserveAspectRatio="xMidYMid meet" clip-path="url(#${id}-left)"/>
      <image href="${images.monitorDark}" x="${x}" y="${y}" width="${width}" height="${height}"
        preserveAspectRatio="xMidYMid meet" clip-path="url(#${id}-right)"/>
      <path d="M${split} ${y}V${y + height}" stroke="${C.blue}" stroke-width="2" clip-path="url(#${id}-all)"/>
      <rect x="${x}" y="${y}" width="${width}" height="${height}" rx="${radius}" fill="none"
        stroke="${C.white}" stroke-opacity=".15"/>
    </g>
  `;
}

function metric(label, value, x, y, theme = "light", width = 148) {
  const dark = theme === "dark";
  return `
    <rect x="${x}" y="${y}" width="${width}" height="76" rx="12"
      fill="${dark ? C.darkPanel : C.lightSurface}"
      stroke="${dark ? C.white : C.ink}" stroke-opacity="${dark ? ".10" : ".08"}"/>
    ${textLine(label, x + 16, y + 24, 10, dark ? C.tertiaryDark : C.tertiary, {
      mono: true,
      spacing: 1,
    })}
    ${textLine(value, x + 16, y + 57, 23, dark ? C.white : C.ink, {
      mono: true,
      spacing: -.6,
    })}
  `;
}

function flowLines(x1, x2, centerY, theme = "light") {
  const color = theme === "dark" ? C.blueDark : C.blue;
  const rows = [
    ["CLAUDE CODE", -72, C.coral],
    ["CODEX", -24, color],
    ["OPENCODE", 24, theme === "dark" ? C.white : C.ink],
    ["GROK", 72, C.violet],
  ];
  return rows
    .map(([label, offset, dot]) => `
      ${textLine(label, x1, centerY + offset - 10, 9, theme === "dark" ? C.tertiaryDark : C.tertiary, {
        mono: true,
        spacing: .8,
      })}
      <path d="M${x1} ${centerY + offset}C${x1 + 110} ${centerY + offset},${x2 - 85} ${centerY + offset * .38},${x2} ${centerY}"
        fill="none" stroke="${theme === "dark" ? C.white : C.ink}" stroke-opacity=".16"/>
      <circle cx="${x2 - 3}" cy="${centerY + offset * .03}" r="4" fill="${dot}"/>
    `)
    .join("");
}

function galleryHero() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${splitStage(w, h, .54)}
    ${brandMark("light", 58, 52, 205)}
    ${eyebrow("NATIVE · LOCAL · OPEN SOURCE", 60, 170, "light")}
    ${textBlock(["See every", "token."], 56, 275, 72, 72, C.ink, { spacing: -3.5 })}
    ${textBlock(["One calm view for Claude Code, Codex,", "opencode, and Grok on your Mac."], 60, 455, 21, 29, C.secondary, {
      weight: 400,
      spacing: -.35,
    })}
    ${badge("MACOS 14+", 60, 555, "light", 112)}
    ${badge("NO ACCOUNT", 182, 555, "light", 128)}
    ${badge("MIT", 320, 555, "light", 70)}
    ${uiWindow("hero-dark", images.monitorDark, 932, 98, 284, 454, { theme: "dark", radius: 13 })}
    ${uiWindow("hero-light", images.monitorLight, 716, 154, 302, 484, { theme: "light", radius: 13 })}
    <path d="M684 80V680" stroke="${C.blue}" stroke-opacity=".58"/>
    ${textLine("LIGHT", 738, 676, 10, C.tertiaryDark, { mono: true, spacing: 1 })}
    ${textLine("DARK", 1102, 588, 10, C.tertiaryDark, { mono: true, spacing: 1 })}
    ${footer(w, h, 1, 8, "light")}
  `);
}

function galleryLive() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${stage(w, h, "light")}
    ${brandMark("light", 58, 52, 190)}
    ${eyebrow("LIVE TOKEN FLOW", 60, 172, "light")}
    ${textBlock(["Know what is", "running now."], 56, 274, 61, 64, C.ink, { spacing: -2.9 })}
    ${textBlock(["Cumulative tokens, recent pace, trends,", "and context where the source exposes it."], 60, 433, 20, 29, C.secondary, {
      weight: 400,
      spacing: -.25,
    })}
    ${metric("TOKENS", "15.54M", 60, 548, "light", 150)}
    ${metric("PACE", "4.69M/m", 222, 548, "light", 150)}
    ${metric("RUNNING", "5", 384, 548, "light", 124)}
    ${uiWindow("live-ui", images.monitorLight, 810, 58, 402, 644, { theme: "light", radius: 14 })}
    <path d="M744 58V702" stroke="${C.ink}" stroke-opacity=".08"/>
    ${footer(w, h, 2, 8, "light")}
  `);
}

function galleryPrediction() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${stage(w, h, "dark")}
    ${brandMark("dark", 58, 52, 190)}
    ${eyebrow("HISTORY-BASED ESTIMATES", 60, 172, "dark")}
    ${textBlock(["See where the", "work may land."], 56, 274, 61, 64, C.white, { spacing: -2.9 })}
    ${textBlock(["P50 and P90 are estimated locally from", "recent sessions. They are not guarantees."], 60, 433, 20, 29, C.secondaryDark, {
      weight: 400,
      spacing: -.25,
    })}
    ${metric("P50", "2.98M", 60, 548, "dark", 142)}
    ${metric("P90", "8.74M", 214, 548, "dark", 142)}
    ${metric("ETA TO P50", "~13m", 368, 548, "dark", 160)}
    ${uiWindow("predict-ui", images.detailDark, 810, 58, 402, 644, { theme: "dark", radius: 14, shadow: false })}
    <path d="M744 58V702" stroke="${C.white}" stroke-opacity=".08"/>
    ${footer(w, h, 3, 8, "dark")}
  `);
}

function gallerySquad() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${stage(w, h, "light")}
    ${brandMark("light", 58, 52, 190)}
    ${eyebrow("CODEX SQUADS", 60, 172, "light")}
    ${textBlock(["Parent and", "subagents, together."], 56, 274, 58, 62, C.ink, { spacing: -2.8 })}
    ${textBlock(["Keep the coordinator and every worker", "grouped without hiding individual token flow."], 60, 433, 20, 29, C.secondary, {
      weight: 400,
      spacing: -.25,
    })}
    <g transform="translate(60 558)">
      <circle cx="26" cy="32" r="19" fill="${C.blueSoft}" stroke="${C.blue}" stroke-opacity=".42"/>
      <circle cx="26" cy="32" r="5" fill="${C.blue}"/>
      <path d="M45 32H118M118 32V4M118 32V60M118 4H158M118 32H158M118 60H158"
        fill="none" stroke="${C.blue}" stroke-opacity=".45" stroke-width="1.5"/>
      <circle cx="164" cy="4" r="6" fill="${C.blue}"/>
      <circle cx="164" cy="32" r="6" fill="${C.violet}"/>
      <circle cx="164" cy="60" r="6" fill="${C.coral}"/>
      ${badge("1 PARENT", 206, 15, "light", 112)}
      ${badge("3 SUBAGENTS", 328, 15, "light", 145)}
    </g>
    ${uiWindow("squad-ui", images.squadDark, 810, 58, 402, 644, { theme: "dark", radius: 14 })}
    <path d="M744 58V702" stroke="${C.ink}" stroke-opacity=".08"/>
    ${footer(w, h, 4, 8, "light")}
  `);
}

function galleryStats() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${stage(w, h, "dark")}
    ${brandMark("dark", 58, 52, 190)}
    ${eyebrow("7 OR 30 DAYS", 60, 172, "dark")}
    ${textBlock(["Every agent.", "One ledger."], 56, 274, 61, 64, C.white, { spacing: -2.9 })}
    ${textBlock(["Compare usage by agent and model.", "Costs are API-equivalent estimates—not bills."], 60, 433, 20, 29, C.secondaryDark, {
      weight: 400,
      spacing: -.25,
    })}
    ${badge("MODEL BREAKDOWN", 60, 558, "dark", 172)}
    ${badge("DAILY TREND", 244, 558, "dark", 132)}
    ${badge("HEATMAP", 388, 558, "dark", 100)}
    ${uiWindow("stats-ui", images.statsDark, 810, 58, 402, 644, { theme: "dark", radius: 14, shadow: false })}
    <path d="M744 58V702" stroke="${C.white}" stroke-opacity=".08"/>
    ${footer(w, h, 5, 8, "dark")}
  `);
}

function galleryHistory() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${stage(w, h, "light")}
    ${brandMark("light", 58, 52, 190)}
    ${eyebrow("LOCAL HISTORY", 60, 172, "light")}
    ${textBlock(["Find the work", "behind the number."], 56, 274, 59, 62, C.ink, { spacing: -2.8 })}
    ${textBlock(["Search by project or session title, then", "inspect the bounded record only when needed."], 60, 433, 20, 29, C.secondary, {
      weight: 400,
      spacing: -.25,
    })}
    <rect x="60" y="548" width="460" height="54" rx="10" fill="${C.lightSurface}" stroke="${C.ink}" stroke-opacity=".09"/>
    <circle cx="88" cy="574" r="8" fill="none" stroke="${C.secondary}" stroke-width="1.7"/>
    <path d="M94 580l7 7" stroke="${C.secondary}" stroke-width="1.7"/>
    ${textLine("project or session title", 118, 580, 14, C.tertiary, { weight: 400, spacing: 0 })}
    ${textLine("LOCAL", 494, 580, 10, C.blue, { mono: true, anchor: "end", spacing: 1 })}
    ${uiWindow("history-ui", images.historyLight, 810, 58, 402, 644, { theme: "light", radius: 14 })}
    <path d="M744 58V702" stroke="${C.ink}" stroke-opacity=".08"/>
    ${footer(w, h, 6, 8, "light")}
  `);
}

function galleryAppearance() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${splitStage(w, h, .5)}
    ${brandMark("light", 58, 52, 190)}
    ${eyebrow("APPEARANCE + LANGUAGE", 60, 172, "light")}
    ${textBlock(["System. Light.", "Dark."], 56, 274, 61, 64, C.ink, { spacing: -2.9 })}
    ${textBlock(["English by default. Simplified Chinese", "when you want it. Preferences stay local."], 60, 433, 20, 29, C.secondary, {
      weight: 400,
      spacing: -.25,
    })}
    ${uiWindow("settings-light", images.settingsLight, 648, 105, 540, 342, { theme: "light", radius: 14 })}
    ${uiWindow("settings-dark", images.settingsDark, 730, 405, 458, 290, { theme: "dark", radius: 14 })}
    ${textLine("LIGHT", 664, 482, 10, C.tertiaryDark, { mono: true, spacing: 1 })}
    ${textLine("DARK", 1138, 728, 10, C.tertiaryDark, { mono: true, anchor: "end", spacing: 1 })}
    ${footer(w, h, 7, 8, "light")}
  `);
}

function galleryPrivacy() {
  const w = 1270;
  const h = 760;
  return svgShell(w, h, `
    ${stage(w, h, "dark")}
    ${brandMark("dark", 58, 52, 190)}
    ${eyebrow("LOCAL BY ARCHITECTURE", 60, 172, "dark")}
    ${textBlock(["Your sessions", "stay on your Mac."], 56, 274, 61, 64, C.white, { spacing: -2.9 })}
    ${textBlock(["No proxy, API keys, account, telemetry,", "cloud sync, or runtime network requests."], 60, 433, 20, 29, C.secondaryDark, {
      weight: 400,
      spacing: -.25,
    })}
    ${badge("READ-ONLY SOURCES", 60, 558, "dark", 188)}
    ${badge("LOCAL CACHE", 260, 558, "dark", 132)}
    ${flowLines(754, 1004, 382, "dark")}
    <circle cx="1050" cy="382" r="116" fill="${C.darkPanel}" stroke="${C.white}" stroke-opacity=".10"/>
    <circle cx="1050" cy="382" r="84" fill="${C.darkSurface}" stroke="${C.blueDark}" stroke-opacity=".34"/>
    <image href="${images.iconDark}" x="984" y="316" width="132" height="132"/>
    ${textLine("LOCAL CACHE", 1050, 548, 11, C.secondaryDark, { mono: true, anchor: "middle", spacing: 1 })}
    ${footer(w, h, 8, 8, "dark")}
  `);
}

function thumbnail() {
  const w = 240;
  const h = 240;
  return svgShell(w, h, `
    <defs>
      <clipPath id="thumb-left"><rect width="120" height="240"/></clipPath>
      <clipPath id="thumb-right"><rect x="120" width="120" height="240"/></clipPath>
    </defs>
    <rect width="120" height="240" fill="${C.lightCanvas}"/>
    <rect x="120" width="120" height="240" fill="${C.darkCanvas}"/>
    <image href="${images.iconLight}" x="40" y="40" width="160" height="160" clip-path="url(#thumb-left)"/>
    <image href="${images.iconDark}" x="40" y="40" width="160" height="160" clip-path="url(#thumb-right)"/>
    <path d="M120 0V240" stroke="${C.blue}" stroke-width="3"/>
    <rect x="1" y="1" width="238" height="238" rx="32" fill="none" stroke="${C.ink}" stroke-opacity=".14" stroke-width="2"/>
  `, 2);
}

function posterComposition(width, height, portrait = false) {
  const split = portrait ? .44 : .45;
  const left = width * split;
  const margin = portrait ? 64 : 84;
  const headlineSize = portrait ? 86 : 112;
  const headlineY = portrait ? 308 : 382;
  const lineHeight = portrait ? 88 : 112;
  const windowWidth = portrait ? 540 : 575;
  const windowHeight = windowWidth * 1.6;
  const windowX = portrait ? 480 : 1260;
  const windowY = portrait ? 316 : 54;
  const flowX = portrait ? 66 : 700;
  return `
    ${splitStage(width, height, split)}
    ${brandMark("light", margin, portrait ? 62 : 74, portrait ? 230 : 252)}
    ${eyebrow("LOCAL OBSERVABILITY FOR AI CODING AGENTS", margin, portrait ? 202 : 224, "light")}
    ${textBlock(["See every", "token."], margin - 4, headlineY, headlineSize, lineHeight, C.ink, { spacing: portrait ? -4.4 : -5.2 })}
    ${textBlock(["Claude Code · Codex · opencode · Grok", "No proxy. No account. No telemetry."], margin, portrait ? 532 : 664, portrait ? 19 : 23, portrait ? 29 : 34, C.secondary, {
      weight: 400,
      spacing: -.25,
    })}
    ${flowLines(flowX, windowX - 32, portrait ? 850 : 520, "dark")}
    ${themeWindow(`poster-${width}`, windowX, windowY, windowWidth, windowHeight, { split: .5, radius: portrait ? 17 : 18 })}
    ${textLine("SYSTEM · LIGHT · DARK", margin, height - (portrait ? 82 : 74), portrait ? 12 : 14, C.secondary, {
      mono: true,
      spacing: 1.2,
    })}
    ${textLine("MACOS 14+ · MIT", width - margin, height - (portrait ? 82 : 74), portrait ? 12 : 14, C.tertiaryDark, {
      mono: true,
      anchor: "end",
      spacing: 1.2,
    })}
  `;
}

function landscapePoster() {
  return svgShell(1920, 1080, posterComposition(1920, 1080, false), 2);
}

function portraitPoster() {
  return svgShell(1080, 1350, posterComposition(1080, 1350, true), 2);
}

function socialCard() {
  const w = 1200;
  const h = 630;
  return svgShell(w, h, `
    ${splitStage(w, h, .48)}
    ${brandMark("light", 52, 46, 192)}
    ${eyebrow("LOCAL OBSERVABILITY", 54, 160, "light")}
    ${textBlock(["See every", "token."], 48, 275, 68, 68, C.ink, { spacing: -3.4 })}
    ${textLine("Four coding agents. One native Mac view.", 54, 445, 20, C.secondary, {
      weight: 400,
      spacing: -.25,
    })}
    ${themeWindow("social-window", 815, 45, 338, 540, { radius: 14 })}
    ${flowLines(610, 790, 340, "dark")}
    ${textLine("MACOS 14+ · LOCAL · MIT", 54, 581, 11, C.secondary, { mono: true, spacing: 1 })}
  `, 2);
}

function youtubeThumbnail() {
  const w = 1280;
  const h = 720;
  return svgShell(w, h, `
    ${splitStage(w, h, .5)}
    ${brandMark("light", 56, 52, 202)}
    ${eyebrow("45 SECOND PRODUCT FILM", 58, 180, "light")}
    ${textBlock(["See every", "token."], 52, 307, 74, 74, C.ink, { spacing: -3.7 })}
    ${textLine("Local observability for AI coding agents.", 58, 493, 21, C.secondary, {
      weight: 400,
      spacing: -.25,
    })}
    ${flowLines(674, 822, 372, "dark")}
    ${themeWindow("youtube-window", 850, 62, 374, 598, { radius: 15 })}
    ${textLine("MACOS 14+ · LOCAL · OPEN SOURCE", 58, 666, 11, C.secondary, { mono: true, spacing: 1 })}
  `, 2);
}

const outputs = [
  ["thumbnail-240.png", 240, 240, thumbnail()],
  ["gallery-01-hero.png", 1270, 760, galleryHero()],
  ["gallery-02-live.png", 1270, 760, galleryLive()],
  ["gallery-03-predict.png", 1270, 760, galleryPrediction()],
  ["gallery-04-squad.png", 1270, 760, gallerySquad()],
  ["gallery-05-stats.png", 1270, 760, galleryStats()],
  ["gallery-06-history.png", 1270, 760, galleryHistory()],
  ["gallery-07-appearance.png", 1270, 760, galleryAppearance()],
  ["gallery-08-local-first.png", 1270, 760, galleryPrivacy()],
  ["poster-1920x1080.png", 1920, 1080, landscapePoster()],
  ["poster-1080x1350.png", 1080, 1350, portraitPoster()],
  ["social-card-1200x630.png", 1200, 630, socialCard()],
  ["youtube-thumbnail-1280x720.png", 1280, 720, youtubeThumbnail()],
];

async function main() {
  try {
    execFileSync("rsvg-convert", ["--version"], { stdio: "ignore" });
  } catch {
    throw new Error(
      "rsvg-convert is required. Install librsvg before generating launch assets.",
    );
  }

  const activeNames = new Set(outputs.map(([name]) => name));
  for (const file of fs.readdirSync(OUT)) {
    if (file.endsWith(".png") && !activeNames.has(file) && file.startsWith("gallery-")) {
      fs.rmSync(path.join(OUT, file));
    }
  }

  const tempDir = fs.mkdtempSync(path.join(os.tmpdir(), "tokenscope-assets-"));
  try {
    for (const [name, width, height, svg] of outputs) {
      const file = path.join(OUT, name);
      const source = path.join(tempDir, `${name}.svg`);
      fs.writeFileSync(source, svg);
      execFileSync(
        "rsvg-convert",
        ["-w", String(width), "-h", String(height), source, "-o", file],
        { stdio: "inherit" },
      );

      const metadata = pngDimensions(file);
      if (metadata.width !== width || metadata.height !== height) {
      throw new Error(
        `${name}: expected ${width}×${height}, got ${metadata.width}×${metadata.height}`,
      );
      }

      const bytes = fs.statSync(file).size;
      if (name === "thumbnail-240.png" && bytes >= 3 * 1024 * 1024) {
        throw new Error(`${name}: Product Hunt thumbnail must stay below 3 MB`);
      }
      process.stdout.write(
        `${name}\t${metadata.width}×${metadata.height}\t${Math.ceil(bytes / 1024)} KB\n`,
      );
    }
  } finally {
    fs.rmSync(tempDir, { recursive: true, force: true });
  }
}

main().catch((error) => {
  console.error(error);
  process.exitCode = 1;
});
