import SwiftUI
import AppKit

// MARK: - Design tokens
//
// "Control Center 的延伸,不是网站":一层真玻璃 (.hudWindow),其上所有层级
// 用 Surface 不透明度阶梯 + 0.5-1pt 发丝描边构成,零多层阴影、零二次 blur。
// 色彩纪律 90/8/2:~90% 中性表面;~8% agent 品牌色只做身份(状态点、
// sparkline、进度填充、badge),每卡最多 3 个触点;~2% 琥珀/红只做阈值告警。
// 字体:rounded 只给数字(负字距 + monospacedDigit),标题正文用默认 SF。

extension Color {
    /// Appearance-dynamic color (macOS light/dark).
    init(light: NSColor, dark: NSColor) {
        self.init(nsColor: NSColor(name: nil) { appearance in
            appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua ? dark : light
        })
    }
}

extension NSColor {
    static func rgb(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
        NSColor(
            srgbRed: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: alpha
        )
    }
}

/// Opacity ladder over the single glass layer. Elevation = brighter fill,
/// never a second blur or stacked shadows. Each layer boosts its alpha when
/// the system asks for increased contrast.
enum Surface {
    /// Card plate resting on the glass.
    static let card = layer(light: 0.045, dark: 0.055, contrastBoost: 0.03)
    /// Recessed wells: progress tracks, search field, sparkline floor.
    static let inset = layer(light: 0.035, dark: 0.03, contrastBoost: 0.03)
    /// Hover rows / floating layers.
    static let raised = layer(light: 0.07, dark: 0.09, contrastBoost: 0.05)
    /// 0.5-1pt hairlines.
    static let hairline = layer(light: 0.09, dark: 0.08, contrastBoost: 0.15)
    /// An emphasized hairline: focus rings. Must out-weigh `hairline` in every
    /// appearance — including Increase Contrast, where a frozen opacity would
    /// let the idle border overtake the focused one and invert the indicator.
    static let hairlineStrong = layer(light: 0.24, dark: 0.30, contrastBoost: 0.20)
    /// Top-lit stroke pair for card rims.
    static let strokeTop = layer(light: 0.10, dark: 0.17, contrastBoost: 0.11)
    static let strokeBottom = layer(light: 0.03, dark: 0.04, contrastBoost: 0.08)

    /// Black-on-light / white-on-dark at the given alphas, re-resolved per
    /// draw so Increase Contrast picks up without relaunch.
    private static func layer(light: CGFloat, dark: CGFloat, contrastBoost: CGFloat) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
            let boost = NSWorkspace.shared.accessibilityDisplayShouldIncreaseContrast ? contrastBoost : 0
            let alpha = (isDark ? dark : light) + boost
            return isDark
                ? NSColor(srgbRed: 1, green: 1, blue: 1, alpha: alpha)
                : NSColor(srgbRed: 0, green: 0, blue: 0, alpha: alpha)
        })
    }
}

enum Metrics {
    /// Every control in a tab's control row is exactly this tall, so the row
    /// reads as one strip instead of two unrelated widgets at two heights.
    static let control: CGFloat = 24
}

/// The chrome a dropdown wears in a control row: category icon, current value,
/// and a chevron that admits it opens something.
///
/// This must be the label of a `.menuStyle(.button) + .buttonStyle(.plain)`
/// Menu. `.borderlessButton` hands the label to AppKit, which silently drops
/// `background` and `foregroundStyle` — the control renders as bare white text
/// next to fully-styled neighbours.
struct MenuCapsule: View {
    let icon: String
    let value: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: icon).font(.system(size: 9))
            Text(value).font(.system(size: 10.5, weight: .medium))
            Image(systemName: "chevron.down")
                .font(.system(size: 7, weight: .semibold))
                .opacity(0.55)
        }
        .foregroundStyle(.secondary)
        .padding(.horizontal, 9)
        .frame(height: Metrics.control)
        .background(Surface.inset, in: Capsule())
        .contentShape(Capsule())
    }
}

/// The brand lockup: the mark, then the wordmark.
///
/// Set by the brand kit, not by taste:
///   - the name is "tokenScope" — lowercase t, one word, one colour.
///     The kit explicitly forbids giving "Scope" its own colour, and an earlier
///     version of this view split the two halves by weight and tone. That is the
///     same move the rule bars, so it is gone.
///   - Inter, ~450 weight, tracking -0.043em (the kit's own -3.1 at 72px).
///   - clear space is at least one token square (x = size/8 at the mark's scale).
struct Wordmark: View {
    var size: CGFloat = 15
    /// Wordmark colour. Scope Ink on light surfaces, White on dark.
    var ink: Color = .primary

    var body: some View {
        HStack(spacing: size * 0.42) {
            // Ink is the middle 110 of the mark's 128 box, so the box is scaled
            // to put the ring's diameter at the wordmark's cap height (~0.72em).
            BrandMark(size: size * 0.72 * 128 / 110, ring: ink)
            Text("tokenScope")
                .font(.brandUI(size: size, weight: .regular))
                .tracking(-0.043 * size)
                .foregroundStyle(ink)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("tokenScope")
    }
}

/// Threshold semantics only (context >70%/>85%, past-P90). Never identity.
enum Thermal {
    static let amber = Color(light: .rgb(0xB16A00), dark: .rgb(0xF5A623))
    static let red = Color(light: .rgb(0xC93A36), dark: .rgb(0xFF5C5C))
}

/// The only three animation curves in the app. Monitoring data stays calm:
/// zero bounce for values, snap only for controls.
enum Motion {
    /// Number rolls, bar fills, sparkline pushes.
    static let value: Animation = .smooth(duration: 0.35)
    /// Card insert/remove, collapse/expand.
    static let layout: Animation = .smooth(duration: 0.4)
    /// Tab thumb, chip selection.
    static let pop: Animation = .snappy(duration: 0.3)
}

extension AgentKind {
    /// Identity color — the OFFICIAL brand hue (see BrandLogos.swift sources):
    /// Claude coral #D97757; Codex periwinkle #7791F7 (mid stop of the official
    /// icon gradient; light mode uses the gradient's deep stop #3128F5 for
    /// contrast); opencode is officially monochrome — off-white #F1ECEC on
    /// dark, ink #211E1E on light (its own dark/light logo assets); Grok is
    /// monochrome black/white (xAI identity).
    var color: Color {
        switch self {
        case .claudeCode: return Color(light: .rgb(0xC75A33), dark: .rgb(0xD97757))
        case .codex: return Color(light: .rgb(0x3128F5), dark: .rgb(0x7791F7))
        case .openCode: return Color(light: .rgb(0x211E1E), dark: .rgb(0xF1ECEC))
        case .grok: return Color(light: .rgb(0x050505), dark: .rgb(0xFCFCFC))
        }
    }

    /// Legibility variant of the same official hue for 1.5pt strokes and small
    /// text: lifted toward white on dark glass, darkened on light.
    var lineColor: Color {
        switch self {
        case .claudeCode: return Color(light: .rgb(0xB04E28), dark: .rgb(0xE2906F))
        case .codex: return Color(light: .rgb(0x3128F5), dark: .rgb(0x93A8F9))
        case .openCode: return Color(light: .rgb(0x211E1E), dark: .rgb(0xF1ECEC))
        case .grok: return Color(light: .rgb(0x050505), dark: .rgb(0xFCFCFC))
        }
    }
}

// MARK: - Backdrop

/// Frosted-glass backdrop (NSVisualEffectView) for the whole panel.
struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .hudWindow
    var blendingMode: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let v = NSVisualEffectView()
        v.material = material
        v.blendingMode = blendingMode
        v.state = .active
        return v
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = material
        nsView.blendingMode = blendingMode
        nsView.state = .active
    }
}

/// Makes the MenuBarExtra host window transparent so the visual-effect view
/// actually blurs the desktop behind it instead of sitting on an opaque window.
struct WindowGlassConfigurator: NSViewRepresentable {
    private static func apply(to view: NSView) {
        DispatchQueue.main.async {
            guard let window = view.window else { return }
            window.isOpaque = false
            window.backgroundColor = .clear
        }
    }

    func makeNSView(context: Context) -> NSView {
        let view = NSView()
        Self.apply(to: view)
        return view
    }

    func updateNSView(_ nsView: NSView, context: Context) {
        Self.apply(to: nsView)
    }
}

/// One ambient radial glow between the glass and the content, tinted by the
/// dominant running agent. The cheapest possible "the panel knows who's
/// burning" signal — static, only the color crossfades.
struct AmbientGlow: View {
    let agent: AgentKind?

    var body: some View {
        // Bleeds from the top edge like light spilling in from the menu bar —
        // a blob floating mid-panel reads as a smudge instead.
        RadialGradient(
            colors: [(agent?.color ?? .clear).opacity(0.05), .clear],
            center: UnitPoint(x: 0.5, y: -0.1),
            startRadius: 10,
            endRadius: 300
        )
        .animation(.easeInOut(duration: 1.5), value: agent)
        .allowsHitTesting(false)
    }
}

// MARK: - Card plate

/// Neutral plate on the glass: Surface.card fill + top-lit hairline + one
/// soft shadow. A running card's rim glows in its agent color instead —
/// "only the living card lights up".
struct GlassCard<Content: View>: View {
    var tint: Color?
    /// Agent color for the rim of a live card.
    var rim: Color?
    var content: Content

    init(tint: Color? = nil, rim: Color? = nil, @ViewBuilder content: () -> Content) {
        self.tint = tint
        self.rim = rim
        self.content = content()
    }

    var body: some View {
        content
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                // Shadow lives on the shape, never on the container —
                // a container shadow would halo every glyph inside.
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(Surface.card)
                        .shadow(color: .black.opacity(0.18), radius: 8, y: 3)
                    if let tint {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(tint.opacity(0.04))
                    }
                }
            }
            .overlay {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(
                        LinearGradient(
                            colors: [rim?.opacity(0.35) ?? Surface.strokeTop, Surface.strokeBottom],
                            startPoint: .top, endPoint: .bottom
                        ),
                        lineWidth: 1
                    )
            }
    }
}

// MARK: - Typography atoms

/// Field label: 10pt semibold, wide tracking, half-opacity. The counterpart
/// of the tight-tracked big number below it.
struct MetricLabel: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 10, weight: .semibold))
            .tracking(0.8)
            .foregroundStyle(.secondary)
    }
}

/// Big metric: rounded semibold, negative tracking, monospaced digits,
/// numericText roll on change. Unit rides the baseline at 11pt.
struct MetricNumber: View {
    let value: Int
    var size: CGFloat = 32
    var unit: String?
    var color: Color?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 4) {
            Text(value.tokenAbbreviated)
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .tracking(size >= 24 ? -0.6 : -0.2)
                .foregroundStyle(color ?? .primary)
                .contentTransition(reduceMotion ? .identity : .numericText(value: Double(value)))
                .animation(reduceMotion ? nil : Motion.value, value: value)
            if let unit {
                Text(unit)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
        }
        // The headline number must never wrap ("90.20" / "M" on two lines) —
        // it claims its width and the row's trailing chips yield instead.
        .lineLimit(1)
        .fixedSize(horizontal: true, vertical: false)
    }
}

/// 11pt semibold section micro-header — sections separate with whitespace,
/// never dividers.
struct MicroHeader: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(.secondary)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Agent identity

/// App-icon-style badge reproducing each brand's OFFICIAL icon treatment:
/// ivory starburst on Claude coral; gradient blossom on Codex near-black;
/// white pixel-"o" with counter shade on opencode ink; white star on Grok black.
struct AgentBadge: View {
    let agent: AgentKind
    var size: CGFloat = 26

    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.27, style: .continuous)
            .fill(tile)
            .frame(width: size, height: size)
            .overlay { mark }
    }

    private var tile: Color {
        switch agent {
        case .claudeCode: return Brand.claudeCoral
        case .codex: return Brand.codexTile
        case .openCode: return Brand.opencodeTile
        case .grok: return Brand.grokTile
        }
    }

    @ViewBuilder
    private var mark: some View {
        switch agent {
        case .claudeCode:
            ClaudeLogoShape()
                .fill(Brand.claudeMarkIvory)
                .padding(size * 0.15)
        case .codex:
            OpenAILogoShape()
                .fill(Brand.codexGradient)
                .padding(size * 0.18)
        case .openCode:
            ZStack {
                OpenCodeShadeShape().fill(Brand.opencodeShade)
                OpenCodeMarkShape().fill(.white, style: FillStyle(eoFill: true))
            }
            .padding(size * 0.06)
        case .grok:
            // Official mark fills most of the 512² icon field; light padding only.
            GrokMarkShape()
                .fill(Brand.grokMark)
                .padding(size * 0.08)
        }
    }
}

/// Brand pair: official mark + name on a 13% tint capsule.
struct AgentChip: View {
    let agent: AgentKind

    var body: some View {
        HStack(spacing: 4) {
            BrandGlyph(agent: agent, tint: agent.lineColor)
                .frame(width: 9, height: 9)
            Text(agent.displayName)
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(agent.lineColor)
        .padding(.horizontal, 8)
        .padding(.vertical, 3)
        .background(agent.color.opacity(0.14), in: Capsule())
    }
}

// MARK: - Live indicators

/// Scale-out ping: solid dot + expanding fading ring, phase-staggered per card
/// so multiple cards never strobe in sync. Frozen under Reduce Motion.
struct PingDot: View {
    var color: Color
    var phase: Double = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var animating = false

    var body: some View {
        ZStack {
            if !reduceMotion {
                Circle()
                    .stroke(color.opacity(animating ? 0 : 0.6), lineWidth: 1.5)
                    .scaleEffect(animating ? 2.4 : 1)
                    .animation(
                        .easeOut(duration: 2.0).repeatForever(autoreverses: false).delay(phase),
                        value: animating
                    )
            }
            Circle().fill(color)
        }
        .frame(width: 6, height: 6)
        .accessibilityHidden(true)
        .onAppear { animating = true }
    }
}

/// Context-window fill as a ring: quiet neutral below 70%, amber to 85%,
/// red past it. Used everywhere context is shown — overview rows, squad rows,
/// and the full task card (a full-width bar competed with the prediction band).
struct MiniContextRing: View {
    let fraction: Double
    var size: CGFloat = 15

    private var color: Color {
        if fraction >= 0.85 { return Thermal.red }
        if fraction >= 0.7 { return Thermal.amber }
        return .primary.opacity(0.5)
    }

    var body: some View {
        ZStack {
            Circle().stroke(Color.primary.opacity(0.12), lineWidth: 2.4)
            Circle()
                .trim(from: 0, to: max(0.03, min(1, fraction)))
                .stroke(color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.3), value: fraction)
                .animation(.easeInOut(duration: 0.3), value: color)
        }
        .frame(width: size, height: size)
        .accessibilityLabel("上下文 \(Int(fraction * 100))%")
    }
}

/// Small capsule chip: value text on a tinted capsule (brand pair).
struct Chip: View {
    let text: String
    var tint: Color
    var icon: String?

    var body: some View {
        HStack(spacing: 3) {
            if let icon {
                Image(systemName: icon).font(.system(size: 8, weight: .bold))
            }
            Text(text)
                .font(.system(size: 10, weight: .medium, design: .rounded))
                .monospacedDigit()
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(tint.opacity(0.13), in: Capsule())
    }
}

/// Period-over-period delta badge. Identity-colored (spend is not a verdict).
struct DeltaBadge: View {
    let fraction: Double
    let tint: Color

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: fraction >= 0 ? "arrow.up.right" : "arrow.down.right")
                .font(.system(size: 7, weight: .bold))
            Text(Self.label(fraction))
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .monospacedDigit()
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(tint.opacity(0.13), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("较上期\(fraction >= 0 ? "增长" : "下降") \(Self.label(fraction))")
    }

    /// A 200× swing is real but unreadable — cap the label, keep the arrow.
    private static func label(_ fraction: Double) -> String {
        let pct = abs(fraction) * 100
        if pct >= 1000 { return "10×+" }
        if pct >= 200 { return "\(String(format: "%.0f", pct / 100))×" }
        return "\(Int(pct))%"
    }
}

// MARK: - Capsule segmented control

/// Capsule segmented control with a sliding thumb: transparent chrome,
/// selected = raised fill + full-white text.
struct CapsuleSegmented<T: Hashable>: View {
    @Binding var selection: T
    let options: [(T, String)]
    @Namespace private var ns

    var body: some View {
        HStack(spacing: 2) {
            ForEach(options, id: \.0) { option in
                let selected = option.0 == selection
                Button {
                    withAnimation(Motion.pop) { selection = option.0 }
                } label: {
                    Text(option.1)
                        .font(.system(size: 11.5, weight: selected ? .semibold : .regular))
                        .foregroundStyle(selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background {
                            if selected {
                                Capsule()
                                    .fill(Surface.raised)
                                    .overlay {
                                        Capsule().strokeBorder(Surface.strokeTop, lineWidth: 1)
                                    }
                                    .matchedGeometryEffect(id: "thumb", in: ns)
                            }
                        }
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
        .padding(2)
        .background(Surface.inset, in: Capsule())
    }
}

// MARK: - Empty state

/// One SF Symbol + one sentence, total height < 120pt. No mascots.
struct EmptyState: View {
    let icon: String
    let title: String
    var subtitle: String?
    var actionLabel: String?
    var action: (() -> Void)?

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(.quaternary)
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(.secondary)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }
            if let actionLabel, let action {
                Button(action: action) {
                    Text(actionLabel)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 48)
    }
}

// MARK: - Row hover

/// Hover highlight for list rows: fill fades in over 0.12s. Color only —
/// never scale, never offset.
struct HoverHighlight: ViewModifier {
    @State private var hovering = false

    func body(content: Content) -> some View {
        content
            .background(
                hovering ? Surface.raised : .clear,
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .animation(.easeOut(duration: 0.12), value: hovering)
            .onHover { hovering = $0 }
    }
}

extension View {
    func hoverHighlight() -> some View { modifier(HoverHighlight()) }
}

// MARK: - Entrance stagger

/// Fade+rise entrance for the first N cards, played once per appearance.
/// `enabled: false` renders statically with the same view identity, so a row
/// crossing the stagger boundary never flickers.
struct StaggeredAppear: ViewModifier {
    let index: Int
    let enabled: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var shown: Bool

    init(index: Int, enabled: Bool = true) {
        self.index = index
        self.enabled = enabled
        _shown = State(initialValue: !enabled)
    }

    func body(content: Content) -> some View {
        content
            .opacity(shown ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 10)
            .onAppear {
                guard !shown else { return }
                withAnimation(Motion.value.delay(Double(min(index, 5)) * 0.05)) {
                    shown = true
                }
            }
    }
}

extension View {
    /// Entrance for the first screenful only — pass `enabled: false` for
    /// rows that scroll in later so they never replay it.
    func staggeredAppear(index: Int, enabled: Bool = true) -> some View {
        modifier(StaggeredAppear(index: index, enabled: enabled))
    }
}
