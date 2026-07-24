import SwiftUI
import AppKit

// MARK: - Design tokens
//
// Codex-style surface logic: light mode uses a #f6f6f6 underlay, white
// surfaces, and low-contrast borders. Dark mode uses a deliberate solid-color
// staircase (#141414 → #181818 → #232323 → #282828 → #2d2d2d → #363636).
// The two appearances share semantic roles, not one inverted opacity ladder.
//
// Agent hues are data ink only: status dots, series, sparklines, and compact
// identity marks. They never tint the window, card surface, or focus state.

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

enum Theme {
    static let appBackground = Color(light: .rgb(0xF6F6F6), dark: .rgb(0x141414))
    static let surface = Color(light: .rgb(0xFFFFFF), dark: .rgb(0x181818))
    static let panel = Color(light: .rgb(0xFFFFFF), dark: .rgb(0x232323))
    static let inset = Color(light: .rgb(0xF6F6F6), dark: .rgb(0x282828))
    static let control = Color(light: .rgb(0xFFFFFF), dark: .rgb(0x2D2D2D))
    static let popover = Color(light: .rgb(0xFFFFFF), dark: .rgb(0x363636))

    static let borderLight = semanticAlpha(lightHex: 0x1A1C1F, light: 0.049, dark: 0.042)
    static let border = semanticAlpha(lightHex: 0x1A1C1F, light: 0.078, dark: 0.084)
    static let borderHeavy = semanticAlpha(lightHex: 0x1A1C1F, light: 0.117, dark: 0.156)
    static let selected = semanticAlpha(lightHex: 0x1A1C1F, light: 0.049, dark: 0.052)
    static let hover = semanticAlpha(lightHex: 0x1A1C1F, light: 0.053, dark: 0.078)
    static let pressed = semanticAlpha(lightHex: 0x1A1C1F, light: 0.039, dark: 0.12)

    static let textPrimary = Color(light: .rgb(0x1A1C1F), dark: .rgb(0xFFFFFF))
    static let textSecondary = Color(
        light: .rgb(0x1A1C1F, 0.695),
        dark: .rgb(0xFFFFFF, 0.71)
    )
    static let textTertiary = Color(
        light: .rgb(0x1A1C1F, 0.495),
        dark: .rgb(0xFFFFFF, 0.498)
    )
    static let focus = Color(light: .rgb(0x339CFF), dark: .rgb(0x83C3FF, 0.76))
    static let accentSoft = Color(light: .rgb(0xE5F2FF), dark: .rgb(0x0D273F))

    private static func semanticAlpha(
        lightHex: UInt32,
        light: CGFloat,
        dark: CGFloat
    ) -> Color {
        Color(
            light: .rgb(lightHex, light),
            dark: .rgb(0xFFFFFF, dark)
        )
    }
}

/// Compatibility names used throughout the views. The values are semantic,
/// appearance-specific solids and overlays—not a global glass opacity ladder.
enum Surface {
    static let canvas = Theme.appBackground
    static let main = Theme.surface
    static let card = Theme.panel
    static let inset = Theme.inset
    static let control = Theme.control
    static let raised = Theme.popover
    static let hover = Theme.hover
    static let selected = Theme.selected
    static let pressed = Theme.pressed
    static let hairline = Theme.border
    static let hairlineStrong = Theme.focus
    static let strokeTop = Theme.borderHeavy
    static let strokeBottom = Theme.borderLight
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
        .foregroundStyle(Theme.textSecondary)
        .padding(.horizontal, 9)
        .frame(height: Metrics.control)
        .background(Surface.control, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(Surface.hairline, lineWidth: 0.5)
        }
        .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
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
    var ink: Color = Theme.textPrimary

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

// MARK: - Card plate

/// Legacy call-site name, now a neutral solid panel. Agent identity is carried
/// by the content (status dot, logo, series) rather than tinting the container.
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
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Surface.card)
            }
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .strokeBorder(Surface.hairline, lineWidth: 0.5)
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
            .tracking(0.15)
            .foregroundStyle(Theme.textSecondary)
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
                .font(.system(size: size, weight: .semibold, design: .default))
                .monospacedDigit()
                .tracking(size >= 24 ? -0.6 : -0.2)
                .foregroundStyle(color ?? Theme.textPrimary)
                .contentTransition(reduceMotion ? .identity : .numericText(value: Double(value)))
                .animation(reduceMotion ? nil : Motion.value, value: value)
            if let unit {
                Text(unit)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textSecondary)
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
            .foregroundStyle(Theme.textSecondary)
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
    @Environment(\.appLanguage) private var language
    let fraction: Double
    var size: CGFloat = 15

    private var color: Color {
        if fraction >= 0.85 { return Thermal.red }
        if fraction >= 0.7 { return Thermal.amber }
        return .primary.opacity(0.5)
    }

    var body: some View {
        ZStack {
            Circle().stroke(Theme.textPrimary.opacity(0.12), lineWidth: 2.4)
            Circle()
                .trim(from: 0, to: max(0.03, min(1, fraction)))
                .stroke(color, style: StrokeStyle(lineWidth: 2.4, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.easeInOut(duration: 0.3), value: fraction)
                .animation(.easeInOut(duration: 0.3), value: color)
        }
        .frame(width: size, height: size)
        .accessibilityLabel(
            language.format("context.a11y", Int(fraction * 100))
        )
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
                .font(.system(size: 10, weight: .medium, design: .default))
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
    @Environment(\.appLanguage) private var language
    let fraction: Double
    let tint: Color

    var body: some View {
        HStack(spacing: 2) {
            Image(systemName: fraction >= 0 ? "arrow.up.right" : "arrow.down.right")
                .font(.system(size: 7, weight: .bold))
            Text(Self.label(fraction))
                .font(.system(size: 9, weight: .semibold, design: .default))
                .monospacedDigit()
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 5)
        .padding(.vertical, 2)
        .background(tint.opacity(0.13), in: Capsule())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            language.format(
                "delta.a11y",
                language.text(fraction >= 0 ? "delta.increased" : "delta.decreased"),
                Self.label(fraction)
            )
        )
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

/// Compact segmented control with a sliding neutral selection plate.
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
                        .foregroundStyle(
                            selected
                                ? AnyShapeStyle(Theme.textPrimary)
                                : AnyShapeStyle(Theme.textSecondary)
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background {
                            if selected {
                                RoundedRectangle(cornerRadius: 7, style: .continuous)
                                    .fill(Surface.raised)
                                    .overlay {
                                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                                            .strokeBorder(Surface.hairline, lineWidth: 0.5)
                                    }
                                    .matchedGeometryEffect(id: "thumb", in: ns)
                            }
                        }
                        .contentShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(selected ? [.isSelected] : [])
            }
        }
        .padding(2)
        .background(Surface.inset, in: RoundedRectangle(cornerRadius: 9, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 9, style: .continuous)
                .strokeBorder(Surface.hairline, lineWidth: 0.5)
        }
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
                .foregroundStyle(Theme.textTertiary)
            Text(title)
                .font(.system(size: 13))
                .foregroundStyle(Theme.textSecondary)
            if let subtitle {
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.textTertiary)
                    .multilineTextAlignment(.center)
            }
            if let actionLabel, let action {
                Button(action: action) {
                    Text(actionLabel)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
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
                hovering ? Surface.hover : .clear,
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
