import React from 'react';
import {
  AbsoluteFill,
  Audio,
  Easing,
  Img,
  interpolate,
  Sequence,
  spring,
  staticFile,
  useCurrentFrame,
  useVideoConfig,
} from 'remotion';

const C = {
  lightCanvas: '#F6F6F6',
  lightSurface: '#FFFFFF',
  darkCanvas: '#141414',
  darkSurface: '#181818',
  darkPanel: '#232323',
  darkControl: '#2D2D2D',
  ink: '#1A1C1F',
  white: '#FFFFFF',
  secondary: '#65686D',
  secondaryDark: '#B7B7B7',
  tertiary: '#8C8F94',
  tertiaryDark: '#858585',
  blue: '#339CFF',
  blueDark: '#83C3FF',
  blueSoft: '#E5F2FF',
  blueSoftDark: '#0D273F',
  coral: '#E88763',
  violet: '#858BFF',
};

const FPS = 60;
const fontStack = 'TokenScope Inter, Inter, sans-serif';
const ease = Easing.bezier(0.22, 1, 0.36, 1);

const clamp = {
  extrapolateLeft: 'clamp',
  extrapolateRight: 'clamp',
};

const reveal = (frame, delay = 0, duration = 26) =>
  interpolate(frame, [delay, delay + duration], [0, 1], {
    ...clamp,
    easing: ease,
  });

const Brand = ({theme = 'light', width = 214}) => (
  <Img
    src={staticFile(
      theme === 'dark'
        ? 'brand/tokenScope-logo-reverse.svg'
        : 'brand/tokenScope-logo-primary.svg',
    )}
    style={{width, height: 'auto', display: 'block'}}
  />
);

const Grid = ({theme = 'light'}) => {
  const dark = theme === 'dark';
  return (
    <AbsoluteFill
      style={{
        backgroundColor: dark ? C.darkCanvas : C.lightCanvas,
        backgroundImage: `linear-gradient(${dark ? 'rgba(255,255,255,.035)' : 'rgba(26,28,31,.03)'} 1px, transparent 1px), linear-gradient(90deg, ${dark ? 'rgba(255,255,255,.035)' : 'rgba(26,28,31,.03)'} 1px, transparent 1px)`,
        backgroundSize: '64px 64px',
      }}
    />
  );
};

const SplitGrid = ({split = 0.5}) => (
  <AbsoluteFill>
    <div
      style={{
        position: 'absolute',
        inset: 0,
        right: `${(1 - split) * 100}%`,
        backgroundColor: C.lightCanvas,
        backgroundImage:
          'linear-gradient(rgba(26,28,31,.03) 1px, transparent 1px), linear-gradient(90deg, rgba(26,28,31,.03) 1px, transparent 1px)',
        backgroundSize: '64px 64px',
      }}
    />
    <div
      style={{
        position: 'absolute',
        inset: 0,
        left: `${split * 100}%`,
        backgroundColor: C.darkCanvas,
        backgroundImage:
          'linear-gradient(rgba(255,255,255,.035) 1px, transparent 1px), linear-gradient(90deg, rgba(255,255,255,.035) 1px, transparent 1px)',
        backgroundSize: '64px 64px',
      }}
    />
    <div
      style={{
        position: 'absolute',
        left: `${split * 100}%`,
        top: 0,
        bottom: 0,
        width: 2,
        background: C.blue,
      }}
    />
  </AbsoluteFill>
);

const Shell = ({theme = 'light', split, children}) => {
  const frame = useCurrentFrame();
  const sweep = interpolate(frame, [0, 22], [-80, 2000], {
    ...clamp,
    easing: ease,
  });
  return (
    <AbsoluteFill
      style={{
        fontFamily: fontStack,
        overflow: 'hidden',
        color: theme === 'dark' ? C.white : C.ink,
      }}
    >
      {split == null ? <Grid theme={theme} /> : <SplitGrid split={split} />}
      {children}
      <div
        style={{
          position: 'absolute',
          top: 0,
          bottom: 0,
          left: sweep,
          width: 2,
          background: C.blue,
          opacity: interpolate(frame, [0, 6, 18, 22], [0, 0.8, 0.5, 0], clamp),
        }}
      />
    </AbsoluteFill>
  );
};

const SceneIndex = ({index, theme = 'light'}) => (
  <div
    style={{
      position: 'absolute',
      top: 74,
      right: 820,
      display: 'flex',
      gap: 12,
      alignItems: 'center',
      color: theme === 'dark' ? C.tertiaryDark : C.tertiary,
      fontSize: 15,
      fontWeight: 650,
      letterSpacing: 2,
    }}
  >
    <span style={{width: 28, height: 2, backgroundColor: C.blue}} />
    {String(index).padStart(2, '0')} / 08
  </div>
);

const FeatureCopy = ({
  frame,
  kicker,
  title,
  subtitle,
  theme = 'light',
  style,
  titleSize = 74,
}) => {
  const a = reveal(frame, 4, 24);
  const b = reveal(frame, 12, 30);
  const c = reveal(frame, 28, 28);
  const dark = theme === 'dark';
  return (
    <div style={{...style}}>
      <div
        style={{
          opacity: a,
          transform: `translateY(${14 * (1 - a)}px)`,
          color: dark ? C.blueDark : C.blue,
          fontSize: 17,
          fontWeight: 720,
          letterSpacing: 4.2,
          marginBottom: 28,
        }}
      >
        {kicker}
      </div>
      <div
        style={{
          opacity: b,
          transform: `translateY(${24 * (1 - b)}px)`,
          color: dark ? C.white : C.ink,
          fontSize: titleSize,
          lineHeight: 1.02,
          fontWeight: 660,
          letterSpacing: -4.2,
          whiteSpace: 'pre-line',
        }}
      >
        {title}
      </div>
      <div
        style={{
          opacity: c,
          transform: `translateY(${18 * (1 - c)}px)`,
          color: dark ? C.secondaryDark : C.secondary,
          fontSize: 24,
          lineHeight: 1.48,
          letterSpacing: -0.55,
          marginTop: 32,
          whiteSpace: 'pre-line',
        }}
      >
        {subtitle}
      </div>
    </div>
  );
};

const AppShot = ({src, theme = 'light', duration, style}) => {
  const frame = useCurrentFrame();
  const p = spring({
    frame,
    fps: FPS,
    config: {damping: 25, stiffness: 125, mass: 0.8},
  });
  const fade = interpolate(
    frame,
    [0, 12, duration - 12, duration],
    [0, 1, 1, 0.9],
    clamp,
  );
  const drift = interpolate(frame, [0, duration], [3, -3], clamp);
  const dark = theme === 'dark';
  return (
    <div
      style={{
        position: 'absolute',
        overflow: 'hidden',
        borderRadius: 16,
        backgroundColor: dark ? C.darkSurface : C.lightSurface,
        border: `1px solid ${dark ? 'rgba(255,255,255,.13)' : 'rgba(26,28,31,.10)'}`,
        boxShadow: dark
          ? '0 22px 64px rgba(0,0,0,.28)'
          : '0 20px 56px rgba(26,28,31,.12)',
        opacity: fade,
        transform: `translateY(${24 * (1 - p)}px) scale(${0.985 + 0.015 * p})`,
        ...style,
      }}
    >
      <Img
        src={staticFile(src)}
        style={{
          width: '100%',
          height: '100%',
          objectFit: 'cover',
          transform: `translateY(${drift}px) scale(1.008)`,
        }}
      />
    </div>
  );
};

const Still = ({src, theme = 'light', style, delay = 0}) => {
  const frame = useCurrentFrame();
  const p = spring({
    frame: Math.max(0, frame - delay),
    fps: FPS,
    config: {damping: 25, stiffness: 120, mass: 0.85},
  });
  const dark = theme === 'dark';
  return (
    <div
      style={{
        position: 'absolute',
        overflow: 'hidden',
        borderRadius: 16,
        backgroundColor: dark ? C.darkSurface : C.lightSurface,
        border: `1px solid ${dark ? 'rgba(255,255,255,.13)' : 'rgba(26,28,31,.10)'}`,
        boxShadow: dark
          ? '0 22px 64px rgba(0,0,0,.30)'
          : '0 20px 56px rgba(26,28,31,.12)',
        opacity: p,
        transform: `translateY(${24 * (1 - p)}px) scale(${0.98 + 0.02 * p})`,
        ...style,
      }}
    >
      <Img src={staticFile(src)} style={{width: '100%', height: '100%', objectFit: 'cover'}} />
    </div>
  );
};

const Metric = ({label, value, theme = 'light', delay = 0, style}) => {
  const frame = useCurrentFrame();
  const p = reveal(frame, delay, 22);
  const dark = theme === 'dark';
  return (
    <div
      style={{
        width: 190,
        height: 96,
        padding: '18px 20px',
        boxSizing: 'border-box',
        borderRadius: 12,
        background: dark ? C.darkPanel : C.lightSurface,
        border: `1px solid ${dark ? 'rgba(255,255,255,.10)' : 'rgba(26,28,31,.08)'}`,
        opacity: p,
        transform: `translateY(${16 * (1 - p)}px)`,
        ...style,
      }}
    >
      <div
        style={{
          color: dark ? C.tertiaryDark : C.tertiary,
          fontSize: 12,
          fontWeight: 650,
          letterSpacing: 2,
          marginBottom: 10,
        }}
      >
        {label}
      </div>
      <div
        style={{
          color: dark ? C.white : C.ink,
          fontSize: 28,
          fontWeight: 650,
          letterSpacing: -1.2,
          fontVariantNumeric: 'tabular-nums',
        }}
      >
        {value}
      </div>
    </div>
  );
};

const HookScene = ({duration}) => {
  const frame = useCurrentFrame();
  const title = reveal(frame, 12, 34);
  const number = reveal(frame, 38, 24);
  const traces = [
    ['CLAUDE CODE', '5.46M', C.coral],
    ['CODEX', '6.72M', C.blueDark],
    ['OPENCODE', '1.18M', C.white],
    ['GROK', '2.18M', C.violet],
  ];
  const tokenValue = 15_540_000 + Math.max(0, frame - 48) * 67.5;

  return (
    <Shell split={0.5}>
      <div style={{position: 'absolute', left: 92, top: 76}}>
        <Brand theme="light" width={212} />
      </div>
      <div
        style={{
          position: 'absolute',
          left: 86,
          top: 290,
          width: 760,
          opacity: title,
          transform: `translateY(${28 * (1 - title)}px)`,
          color: C.ink,
          fontSize: 96,
          lineHeight: 0.99,
          letterSpacing: -5.8,
          fontWeight: 660,
        }}
      >
        See every
        <br />
        token.
      </div>
      <div
        style={{
          position: 'absolute',
          left: 92,
          bottom: 96,
          color: C.secondary,
          fontSize: 24,
          letterSpacing: -0.5,
        }}
      >
        Local observability for AI coding agents.
      </div>

      <div
        style={{
          position: 'absolute',
          left: 1080,
          top: 192,
          opacity: number,
          color: C.secondaryDark,
          fontSize: 16,
          letterSpacing: 3.5,
          fontWeight: 650,
        }}
      >
        LIVE TOKEN FLOW
      </div>
      <div
        style={{
          position: 'absolute',
          left: 1076,
          top: 232,
          opacity: number,
          color: C.white,
          fontSize: 58,
          fontWeight: 650,
          letterSpacing: -2.5,
          fontVariantNumeric: 'tabular-nums',
        }}
      >
        {Math.round(tokenValue).toLocaleString('en-US')}
      </div>
      <div
        style={{
          position: 'absolute',
          left: 1079,
          top: 304,
          opacity: number,
          color: C.coral,
          fontSize: 22,
          fontWeight: 650,
        }}
      >
        +243K / min
      </div>
      <div style={{position: 'absolute', left: 1076, top: 392, width: 650}}>
        {traces.map(([name, value, color], index) => {
          const p = reveal(frame, 58 + index * 8, 20);
          return (
            <div
              key={name}
              style={{
                height: 66,
                borderTop: '1px solid rgba(255,255,255,.09)',
                display: 'grid',
                gridTemplateColumns: '18px 1fr auto',
                alignItems: 'center',
                gap: 16,
                opacity: p,
                transform: `translateX(${24 * (1 - p)}px)`,
              }}
            >
              <span style={{width: 8, height: 8, borderRadius: 8, background: color}} />
              <span style={{color: C.secondaryDark, fontSize: 18}}>{name}</span>
              <span
                style={{
                  color: C.white,
                  fontSize: 18,
                  fontVariantNumeric: 'tabular-nums',
                }}
              >
                {value}
              </span>
            </div>
          );
        })}
      </div>
      <div
        style={{
          position: 'absolute',
          left: 1076,
          bottom: 96,
          width: interpolate(frame, [44, duration - 20], [0, 650], clamp),
          height: 3,
          background: C.blue,
        }}
      />
    </Shell>
  );
};

const LiveScene = ({duration}) => {
  const frame = useCurrentFrame();
  return (
    <Shell theme="light">
      <div style={{position: 'absolute', left: 92, top: 74}}>
        <Brand theme="light" width={196} />
      </div>
      <SceneIndex index={1} theme="light" />
      <FeatureCopy
        frame={frame}
        kicker="LIVE TOKEN FLOW"
        title={'Know what is\nrunning now.'}
        subtitle={'Cumulative tokens, recent pace, trends,\nand context where the source exposes it.'}
        style={{position: 'absolute', left: 92, top: 254, width: 700}}
      />
      <div style={{position: 'absolute', left: 92, top: 726, display: 'flex', gap: 14}}>
        <Metric label="TOKENS" value="15.54M" delay={42} />
        <Metric label="PACE" value="4.69M/m" delay={48} />
        <Metric label="RUNNING" value="5" delay={54} style={{width: 150}} />
      </div>
      <AppShot
        src="stills/monitor-light.png"
        theme="light"
        duration={duration}
        style={{left: 1244, top: 70, width: 600, height: 960}}
      />
      <div
        style={{
          position: 'absolute',
          left: 1140,
          top: 70,
          bottom: 70,
          width: 1,
          background: 'rgba(26,28,31,.08)',
        }}
      />
    </Shell>
  );
};

const AppearanceScene = () => {
  const frame = useCurrentFrame();
  const title = reveal(frame, 8, 28);
  return (
    <Shell split={0.5}>
      <div style={{position: 'absolute', left: 92, top: 74}}>
        <Brand theme="light" width={196} />
      </div>
      <SceneIndex index={2} theme="dark" />
      <div
        style={{
          position: 'absolute',
          top: 138,
          left: 0,
          width: '50%',
          boxSizing: 'border-box',
          paddingRight: 24,
          textAlign: 'right',
          color: C.ink,
          fontSize: 72,
          fontWeight: 660,
          letterSpacing: -4,
          opacity: title,
          transform: `translateY(${22 * (1 - title)}px)`,
        }}
      >
        System. Light.
      </div>
      <div
        style={{
          position: 'absolute',
          top: 138,
          left: '50%',
          width: '50%',
          boxSizing: 'border-box',
          paddingLeft: 24,
          color: C.white,
          fontSize: 72,
          fontWeight: 660,
          letterSpacing: -4,
          opacity: title,
          transform: `translateY(${22 * (1 - title)}px)`,
        }}
      >
        Dark.
      </div>
      <Still
        src="stills/settings-light.png"
        theme="light"
        delay={18}
        style={{left: 136, top: 330, width: 700, height: 444}}
      />
      <Still
        src="stills/settings-dark.png"
        theme="dark"
        delay={28}
        style={{right: 136, top: 330, width: 700, height: 444}}
      />
      <div
        style={{
          position: 'absolute',
          left: 136,
          bottom: 118,
          color: C.secondary,
          fontSize: 21,
          opacity: reveal(frame, 42, 22),
        }}
      >
        English by default · Simplified Chinese in Settings
      </div>
      <div
        style={{
          position: 'absolute',
          right: 136,
          bottom: 118,
          color: C.secondaryDark,
          fontSize: 21,
          opacity: reveal(frame, 42, 22),
        }}
      >
        Preferences stay local on this Mac
      </div>
    </Shell>
  );
};

const PredictionScene = ({duration}) => {
  const frame = useCurrentFrame();
  return (
    <Shell theme="dark">
      <div style={{position: 'absolute', left: 92, top: 74}}>
        <Brand theme="dark" width={196} />
      </div>
      <SceneIndex index={3} theme="dark" />
      <FeatureCopy
        frame={frame}
        kicker="HISTORY-BASED ESTIMATES"
        title={'See where the\nwork may land.'}
        subtitle={'P50 and P90 come from recent local sessions.\nThey are estimates—not guarantees.'}
        theme="dark"
        style={{position: 'absolute', left: 92, top: 240, width: 720}}
      />
      <div style={{position: 'absolute', left: 92, top: 720, display: 'flex', gap: 14}}>
        <Metric label="P50" value="2.98M" theme="dark" delay={42} />
        <Metric label="P90" value="8.74M" theme="dark" delay={48} />
        <Metric label="ETA TO P50" value="~13m" theme="dark" delay={54} />
      </div>
      <AppShot
        src="stills/monitor-detail-dark.png"
        theme="dark"
        duration={duration}
        style={{left: 1244, top: 70, width: 600, height: 960}}
      />
      <div
        style={{
          position: 'absolute',
          left: 1140,
          top: 70,
          bottom: 70,
          width: 1,
          background: 'rgba(255,255,255,.08)',
        }}
      />
    </Shell>
  );
};

const SquadGraphic = () => {
  const frame = useCurrentFrame();
  const p = reveal(frame, 32, 28);
  return (
    <div style={{position: 'absolute', left: 92, top: 700, width: 570, height: 130}}>
      <div
        style={{
          position: 'absolute',
          left: 0,
          top: 36,
          width: 58,
          height: 58,
          borderRadius: 58,
          background: C.blueSoft,
          border: '1px solid rgba(51,156,255,.35)',
        }}
      >
        <span
          style={{
            position: 'absolute',
            left: 24,
            top: 24,
            width: 10,
            height: 10,
            borderRadius: 10,
            background: C.blue,
          }}
        />
      </div>
      <div
        style={{
          position: 'absolute',
          left: 58,
          top: 64,
          width: 160 * p,
          height: 1,
          background: 'rgba(51,156,255,.45)',
        }}
      />
      {[22, 64, 106].map((top, index) => (
        <React.Fragment key={top}>
          <div
            style={{
              position: 'absolute',
              left: 218,
              top: 64,
              width: 70 * p,
              height: 1,
              transformOrigin: 'left',
              transform: `rotate(${index === 0 ? -18 : index === 2 ? 18 : 0}deg)`,
              background: 'rgba(51,156,255,.45)',
            }}
          />
          <div
            style={{
              position: 'absolute',
              left: 288,
              top,
              width: 12,
              height: 12,
              borderRadius: 12,
              background: [C.blue, C.violet, C.coral][index],
              opacity: p,
            }}
          />
        </React.Fragment>
      ))}
      <div
        style={{
          position: 'absolute',
          left: 350,
          top: 47,
          color: C.secondary,
          fontSize: 17,
          opacity: p,
        }}
      >
        1 parent · 3 subagents
      </div>
    </div>
  );
};

const SquadScene = ({duration}) => {
  const frame = useCurrentFrame();
  return (
    <Shell theme="light">
      <div style={{position: 'absolute', left: 92, top: 74}}>
        <Brand theme="light" width={196} />
      </div>
      <SceneIndex index={4} theme="light" />
      <FeatureCopy
        frame={frame}
        kicker="CODEX SQUADS"
        title={'Parent and\nsubagents, together.'}
        subtitle={'Keep the coordinator and every worker grouped\nwithout hiding individual token flow.'}
        titleSize={68}
        style={{position: 'absolute', left: 92, top: 230, width: 760}}
      />
      <SquadGraphic />
      <AppShot
        src="stills/squad-dark.png"
        theme="dark"
        duration={duration}
        style={{left: 1244, top: 70, width: 600, height: 960}}
      />
      <div
        style={{
          position: 'absolute',
          left: 1140,
          top: 70,
          bottom: 70,
          width: 1,
          background: 'rgba(26,28,31,.08)',
        }}
      />
    </Shell>
  );
};

const StatsScene = ({duration}) => {
  const frame = useCurrentFrame();
  return (
    <Shell theme="dark">
      <div style={{position: 'absolute', left: 92, top: 74}}>
        <Brand theme="dark" width={196} />
      </div>
      <SceneIndex index={5} theme="dark" />
      <FeatureCopy
        frame={frame}
        kicker="7 OR 30 DAYS"
        title={'Every agent.\nOne ledger.'}
        subtitle={'Compare usage by agent and model.\nCosts are API-equivalent estimates—not bills.'}
        theme="dark"
        style={{position: 'absolute', left: 92, top: 240, width: 720}}
      />
      <div style={{position: 'absolute', left: 92, top: 720, display: 'flex', gap: 14}}>
        <Metric label="MODEL" value="gpt-5.6" theme="dark" delay={42} />
        <Metric label="WINDOW" value="30 days" theme="dark" delay={48} />
        <Metric label="VIEW" value="Heatmap" theme="dark" delay={54} />
      </div>
      <AppShot
        src="stills/stats-dark.png"
        theme="dark"
        duration={duration}
        style={{left: 1244, top: 70, width: 600, height: 960}}
      />
      <div
        style={{
          position: 'absolute',
          left: 1140,
          top: 70,
          bottom: 70,
          width: 1,
          background: 'rgba(255,255,255,.08)',
        }}
      />
    </Shell>
  );
};

const HistoryScene = ({duration}) => {
  const frame = useCurrentFrame();
  return (
    <Shell theme="light">
      <div style={{position: 'absolute', left: 92, top: 74}}>
        <Brand theme="light" width={196} />
      </div>
      <SceneIndex index={6} theme="light" />
      <FeatureCopy
        frame={frame}
        kicker="LOCAL HISTORY"
        title={'Find the work\nbehind the number.'}
        subtitle={'Search by project or session title, then inspect\nthe bounded record only when needed.'}
        titleSize={68}
        style={{position: 'absolute', left: 92, top: 230, width: 760}}
      />
      <div
        style={{
          position: 'absolute',
          left: 92,
          top: 742,
          width: 650,
          height: 70,
          borderRadius: 12,
          background: C.lightSurface,
          border: '1px solid rgba(26,28,31,.09)',
          display: 'flex',
          alignItems: 'center',
          gap: 20,
          padding: '0 24px',
          boxSizing: 'border-box',
          opacity: reveal(frame, 40, 24),
        }}
      >
        <span
          style={{
            width: 17,
            height: 17,
            borderRadius: 17,
            border: `2px solid ${C.secondary}`,
            display: 'block',
          }}
        />
        <span style={{color: C.tertiary, fontSize: 18}}>project or session title</span>
        <span
          style={{
            marginLeft: 'auto',
            color: C.blue,
            fontSize: 12,
            fontWeight: 650,
            letterSpacing: 2,
          }}
        >
          LOCAL
        </span>
      </div>
      <AppShot
        src="stills/history-light.png"
        theme="light"
        duration={duration}
        style={{left: 1244, top: 70, width: 600, height: 960}}
      />
      <div
        style={{
          position: 'absolute',
          left: 1140,
          top: 70,
          bottom: 70,
          width: 1,
          background: 'rgba(26,28,31,.08)',
        }}
      />
    </Shell>
  );
};

const PrivacyScene = () => {
  const frame = useCurrentFrame();
  const p = reveal(frame, 28, 36);
  const agents = [
    ['CLAUDE CODE', -132, C.coral],
    ['CODEX', -44, C.blueDark],
    ['OPENCODE', 44, C.white],
    ['GROK', 132, C.violet],
  ];
  return (
    <Shell theme="dark">
      <div style={{position: 'absolute', left: 92, top: 74}}>
        <Brand theme="dark" width={196} />
      </div>
      <SceneIndex index={7} theme="dark" />
      <FeatureCopy
        frame={frame}
        kicker="LOCAL BY ARCHITECTURE"
        title={'Your sessions\nstay on your Mac.'}
        subtitle={'No proxy, API keys, account, telemetry,\ncloud sync, or runtime network requests.'}
        theme="dark"
        style={{position: 'absolute', left: 92, top: 240, width: 720}}
      />
      <div style={{position: 'absolute', left: 1040, top: 540}}>
        {agents.map(([name, offset, color]) => (
          <React.Fragment key={name}>
            <div
              style={{
                position: 'absolute',
                left: -120,
                top: offset - 12,
                width: 190,
                color: C.tertiaryDark,
                fontSize: 12,
                letterSpacing: 1.8,
                textAlign: 'right',
                opacity: p,
              }}
            >
              {name}
            </div>
            <div
              style={{
                position: 'absolute',
                left: 100,
                top: offset,
                width: 280 * p,
                height: 1,
                background: 'rgba(255,255,255,.15)',
                transformOrigin: 'right',
                transform: `rotate(${offset * -0.045}deg)`,
              }}
            />
            <div
              style={{
                position: 'absolute',
                left: 372,
                top: offset - 4,
                width: 8,
                height: 8,
                borderRadius: 8,
                background: color,
                opacity: p,
              }}
            />
          </React.Fragment>
        ))}
        <div
          style={{
            position: 'absolute',
            left: 380,
            top: -126,
            width: 252,
            height: 252,
            borderRadius: 252,
            background: C.darkPanel,
            border: '1px solid rgba(255,255,255,.11)',
            boxShadow: '0 0 0 42px rgba(51,156,255,.035)',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            opacity: p,
            transform: `scale(${0.9 + 0.1 * p})`,
          }}
        >
          <Img src={staticFile('brand/tokenScope-icon-reverse.svg')} style={{width: 136}} />
        </div>
        <div
          style={{
            position: 'absolute',
            left: 412,
            top: 168,
            width: 190,
            textAlign: 'center',
            color: C.secondaryDark,
            fontSize: 13,
            letterSpacing: 2.2,
            opacity: p,
          }}
        >
          LOCAL CACHE
        </div>
      </div>
    </Shell>
  );
};

const EndScene = () => {
  const frame = useCurrentFrame();
  const p = spring({
    frame,
    fps: FPS,
    config: {damping: 24, stiffness: 110, mass: 0.9},
  });
  const line = reveal(frame, 22, 30);
  return (
    <Shell theme="light">
      <div
        style={{
          position: 'absolute',
          inset: 0,
          display: 'flex',
          flexDirection: 'column',
          alignItems: 'center',
          justifyContent: 'center',
          transform: `translateY(${24 * (1 - p)}px)`,
          opacity: p,
        }}
      >
        <Brand theme="light" width={430} />
        <div
          style={{
            marginTop: 72,
            color: C.ink,
            fontSize: 64,
            fontWeight: 660,
            letterSpacing: -3.5,
          }}
        >
          See every token.
        </div>
        <div
          style={{
            width: 320 * line,
            height: 4,
            background: C.blue,
            marginTop: 36,
          }}
        />
        <div
          style={{
            marginTop: 42,
            color: C.secondary,
            fontSize: 22,
            letterSpacing: -0.35,
          }}
        >
          Download on GitHub · Open source under MIT
        </div>
      </div>
      <div
        style={{
          position: 'absolute',
          bottom: 72,
          left: 0,
          right: 0,
          textAlign: 'center',
          color: C.tertiary,
          fontSize: 14,
          letterSpacing: 2.2,
        }}
      >
        v1.1.0 · MACOS 14+ · LOCAL FIRST
      </div>
    </Shell>
  );
};

const TIMELINE = {
  hook: [0, 240],
  live: [240, 360],
  appearance: [600, 360],
  prediction: [960, 360],
  squad: [1320, 300],
  stats: [1620, 360],
  history: [1980, 300],
  privacy: [2280, 240],
  end: [2520, 180],
};

export const TokenScopeLaunch = () => {
  const {durationInFrames} = useVideoConfig();
  if (durationInFrames !== 2700) {
    throw new Error(`TokenScopeLaunch expects 2700 frames, got ${durationInFrames}`);
  }
  return (
    <AbsoluteFill style={{backgroundColor: C.darkCanvas}}>
      <Audio src={staticFile('audio/tokenScope-launch.wav')} volume={0.92} />
      <Sequence from={TIMELINE.hook[0]} durationInFrames={TIMELINE.hook[1]}>
        <HookScene duration={TIMELINE.hook[1]} />
      </Sequence>
      <Sequence from={TIMELINE.live[0]} durationInFrames={TIMELINE.live[1]}>
        <LiveScene duration={TIMELINE.live[1]} />
      </Sequence>
      <Sequence from={TIMELINE.appearance[0]} durationInFrames={TIMELINE.appearance[1]}>
        <AppearanceScene />
      </Sequence>
      <Sequence from={TIMELINE.prediction[0]} durationInFrames={TIMELINE.prediction[1]}>
        <PredictionScene duration={TIMELINE.prediction[1]} />
      </Sequence>
      <Sequence from={TIMELINE.squad[0]} durationInFrames={TIMELINE.squad[1]}>
        <SquadScene duration={TIMELINE.squad[1]} />
      </Sequence>
      <Sequence from={TIMELINE.stats[0]} durationInFrames={TIMELINE.stats[1]}>
        <StatsScene duration={TIMELINE.stats[1]} />
      </Sequence>
      <Sequence from={TIMELINE.history[0]} durationInFrames={TIMELINE.history[1]}>
        <HistoryScene duration={TIMELINE.history[1]} />
      </Sequence>
      <Sequence from={TIMELINE.privacy[0]} durationInFrames={TIMELINE.privacy[1]}>
        <PrivacyScene />
      </Sequence>
      <Sequence from={TIMELINE.end[0]} durationInFrames={TIMELINE.end[1]}>
        <EndScene />
      </Sequence>
    </AbsoluteFill>
  );
};
