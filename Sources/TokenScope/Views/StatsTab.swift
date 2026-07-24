import SwiftUI
import Charts

struct StatsTab: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.appLanguage) private var language
    // TS_STATS_DAYS lets --render verification capture the 30-day view.
    @State private var days = ProcessInfo.processInfo.environment["TS_STATS_DAYS"].flatMap(Int.init) ?? 7
    /// The agent whose card is expanded; nil follows the top-ranked agent.
    @State private var expandedAgent: AgentKind?

    /// Agents ranked by usage in the window — the top one is expanded by default.
    private var ranked: [(agent: AgentKind, total: Int, output: Int, sessions: Int)] {
        AgentKind.allCases
            .map { a in
                let t = state.tokens(inLastDays: days, agent: a)
                return (a, t.total, t.output, t.sessions)
            }
            .sorted { $0.1 > $1.1 }
    }

    /// nil expandedAgent (or a stale one) falls back to the top-ranked agent.
    private var effectiveExpanded: AgentKind? {
        let r = ranked
        if let e = expandedAgent, r.contains(where: { $0.agent == e }) { return e }
        return r.first?.agent
    }

    var body: some View {
        demoHooks(scrollBody)
    }

    private var scrollBody: some View {
        ScrollViewReader { demoScrollProxy in
        ScrollView {
            VStack(spacing: 8) {
                Color.clear.frame(height: 0).id("demo.top")
                // A second centered segmented control directly under the tab bar
                // read as a second row of tabs — this is a filter, so it wears
                // the same compact menu the monitor's controls use.
                HStack {
                    periodMenu
                    Spacer()
                }
                .padding(.bottom, 2)

                agentList

                // Cross-agent "who owned which day" only earns its own card in
                // the 30-day view; shorter windows live inside each agent card.
                if days >= 30 {
                    heatmapCard
                }
                Color.clear.frame(height: 0).id("demo.bot")
            }
            .padding(12)
        }
        .onReceive(NotificationCenter.default.publisher(for: Demo.scrollStats)) { n in
            let top = (n.object as? String) == "top"
            withAnimation(.easeInOut(duration: 1.4)) {
                demoScrollProxy.scrollTo(top ? "demo.top" : "demo.bot", anchor: top ? .top : .bottom)
            }
        }
        }
    }

    /// Demo choreography only; inert unless --demo. See DemoMode.swift.
    private func demoHooks<V: View>(_ v: V) -> some View {
        v
            .onReceive(NotificationCenter.default.publisher(for: Demo.setStatsDays)) { n in
                if let d = n.object as? Int { withAnimation(Motion.layout) { days = d } }
            }
            .onReceive(NotificationCenter.default.publisher(for: Demo.setStatsAgent)) { n in
                withAnimation(Motion.layout) { expandedAgent = n.object as? AgentKind }
            }
    }

    private var periodLabel: String {
        switch days {
        case 1: return language.text("period.today")
        case 30: return language.text("period.30_days")
        default: return language.text("period.7_days")
        }
    }

    private var periodMenu: some View {
        Menu {
            Picker(language.text("stats.period.title"), selection: $days) {
                Text(language.text("period.today")).tag(1)
                Text(language.text("period.7_days")).tag(7)
                Text(language.text("period.30_days")).tag(30)
            }
            .pickerStyle(.inline)
        } label: {
            MenuCapsule(icon: "calendar", value: periodLabel)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private var agentList: some View {
        let r = ranked
        let expanded = effectiveExpanded
        let window = max(days, 7)
        let allModels = state.modelStats(inLastDays: days)
        return VStack(spacing: 8) {
            ForEach(r, id: \.agent) { entry in
                let cost = state.cost(inLastDays: days, agent: entry.agent)
                AgentCard(
                    entry: entry,
                    delta: state.tokensDelta(inLastDays: days, agent: entry.agent),
                    costUSD: cost.priced ? cost.usd : nil,
                    expanded: entry.agent == expanded,
                    models: allModels.filter { $0.agent == entry.agent },
                    daily: dailyData(for: entry.agent),
                    window: window,
                    onTap: { withAnimation(Motion.layout) { expandedAgent = entry.agent } }
                )
            }
        }
        .animation(Motion.layout, value: r.map(\.agent))
        .animation(Motion.layout, value: expandedAgent)
    }

    private func dailyData(for agent: AgentKind) -> [DailyUsage] {
        let window = max(days, 7)
        let cutoff = Calendar.current.date(byAdding: .day, value: -(window - 1),
                                           to: Calendar.current.startOfDay(for: Date()))!
        return state.daily.filter { $0.day >= cutoff && $0.agent == agent }
    }

    // MARK: Heatmap (30 天)

    private var heatmapCard: some View {
        GlassCard {
            UsageHeatmap(daily: state.daily)
        }
    }
}

// MARK: - Agent accordion card

/// One agent in the stats accordion. Collapsed: a single summary row.
/// Expanded (default = top-ranked): big totals, per-model breakdown, and the
/// agent's daily trend. Tapping a collapsed card expands it.
struct AgentCard: View {
    @Environment(\.appLanguage) private var language

    let entry: (agent: AgentKind, total: Int, output: Int, sessions: Int)
    let delta: Double?
    let costUSD: Double?
    let expanded: Bool
    let models: [AppState.ModelStat]
    let daily: [DailyUsage]
    let window: Int
    let onTap: () -> Void

    private var agent: AgentKind { entry.agent }

    var body: some View {
        GlassCard(tint: expanded ? agent.color : nil) {
            VStack(alignment: .leading, spacing: expanded ? 10 : 0) {
                if expanded {
                    header
                    metricsRow
                    if !models.isEmpty {
                        Rectangle().fill(Surface.hairline).frame(height: 0.5)
                        modelBreakdown
                    }
                    if daily.count >= 2 {
                        Rectangle().fill(Surface.hairline).frame(height: 0.5)
                        DailyAgentChart(agent: agent, data: daily, window: window)
                    }
                } else {
                    collapsedRow
                }
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(expanded ? [.isSelected] : [.isButton])
    }

    // Collapsed: badge · name · delta · tokens · cost · chevron
    private var collapsedRow: some View {
        HStack(spacing: 8) {
            AgentBadge(agent: agent, size: 16)
            Text(agent.displayName)
                .font(.system(size: 12.5, weight: .semibold))
                .lineLimit(1)
            if let delta {
                DeltaBadge(fraction: delta, tint: agent.lineColor)
            }
            Spacer()
            Text(entry.total.tokenAbbreviated)
                .font(.system(size: 14, weight: .semibold, design: .default))
                .monospacedDigit()
            if let costUSD, costUSD > 0 {
                Text("≈ \(costUSD.usdAbbreviated)")
                    .font(.system(size: 9, design: .default))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textTertiary)
            }
            Image(systemName: "chevron.down")
                .font(.system(size: 9, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
        }
    }

    private var header: some View {
        HStack {
            AgentChip(agent: agent)
            if let delta {
                DeltaBadge(fraction: delta, tint: agent.lineColor)
            }
            Spacer()
            Text(language.sessionCount(entry.sessions))
                .font(.system(size: 10, design: .default))
                .monospacedDigit()
                .foregroundStyle(Theme.textTertiary)
        }
    }

    private var metricsRow: some View {
        HStack(alignment: .bottom, spacing: 16) {
            VStack(alignment: .leading, spacing: 2) {
                MetricLabel(language.text("metric.total_tokens"))
                MetricNumber(value: entry.total, size: 28)
                if let costUSD, costUSD > 0 {
                    Text(language.format("stats.api_equivalent", costUSD.usdAbbreviated))
                        .font(.system(size: 10, design: .default))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textTertiary)
                }
            }
            VStack(alignment: .leading, spacing: 2) {
                MetricLabel(language.text("metric.output"))
                MetricNumber(value: entry.output, size: 16)
            }
            Spacer()
        }
    }

    private var modelBreakdown: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                MicroHeader(language.text("stats.by_model"))
                Text(language.text("stats.api_note"))
                    .font(.system(size: 8.5))
                    .foregroundStyle(Theme.textTertiary)
            }
            let maxTokens = max(models.map(\.tokens).max() ?? 1, 1)
            ForEach(models.prefix(6)) { m in
                modelRow(m, fraction: Double(m.tokens) / Double(maxTokens))
            }
        }
    }

    private func modelRow(_ stat: AppState.ModelStat, fraction: Double) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(stat.model)
                    .font(.system(size: 10, design: .monospaced))
                    .lineLimit(1)
                Spacer()
                Text(stat.tokens.tokenAbbreviated)
                    .font(.system(size: 10, weight: .medium, design: .default))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
                Text(stat.costUSD.map { "≈ \($0.usdAbbreviated)" } ?? "—")
                    .font(.system(size: 10, weight: .medium, design: .default))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textTertiary)
                    .frame(minWidth: 52, alignment: .trailing)
            }
            GeometryReader { geo in
                Capsule()
                    .fill(agent.color.opacity(0.4))
                    .frame(width: max(3, geo.size.width * fraction))
            }
            .frame(height: 2.5)
            .background(Surface.inset, in: Capsule())
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Daily chart row

/// One agent's daily bars: no Y axis, sparse X labels, today at full
/// saturation, history at 45%. Hovering reveals the exact value in the
/// row header instead of a floating tooltip.
struct DailyAgentChart: View {
    @Environment(\.appLanguage) private var language

    let agent: AgentKind
    let data: [DailyUsage]
    let window: Int
    @State private var hovered: DailyUsage?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 4) {
                BrandGlyph(agent: agent, tint: agent.color)
                    .frame(width: 8, height: 8)
                Text(agent.displayName)
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                Spacer()
                if let h = hovered {
                    Text("\(shortDate(h.day)) · \(h.totalTokens.tokenAbbreviated)")
                        .font(.system(size: 9, weight: .medium, design: .default))
                        .monospacedDigit()
                        .foregroundStyle(agent.lineColor)
                        .transition(.opacity)
                }
            }
            chart
        }
    }

    private var chart: some View {
        Chart(data) { d in
            BarMark(
                x: .value(language.text("chart.date"), d.day, unit: .day),
                y: .value(language.text("metric.total_tokens"), d.totalTokens),
                width: .ratio(0.6)
            )
            .foregroundStyle(barStyle(for: d))
            .cornerRadius(2)
        }
        .chartYAxis(.hidden)
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: max(1, window / 7))) { value in
                AxisValueLabel(centered: true) {
                    if let day = value.as(Date.self) {
                        Text(shortDate(day))
                            .font(.system(size: 8))
                            .foregroundStyle(Theme.textSecondary.opacity(0.7))
                    }
                }
            }
        }
        .chartXScale(range: .plotDimension(padding: 4))
        .chartOverlay { proxy in
            GeometryReader { geo in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let pt):
                            guard let plotFrame = proxy.plotFrame else { return }
                            let origin = geo[plotFrame].origin
                            if let day: Date = proxy.value(atX: pt.x - origin.x) {
                                let target = Calendar.current.startOfDay(for: day)
                                withAnimation(.easeOut(duration: 0.12)) {
                                    hovered = data.first { $0.day == target }
                                }
                            }
                        case .ended:
                            withAnimation(.easeOut(duration: 0.12)) { hovered = nil }
                        }
                    }
            }
        }
        .frame(height: 64)
    }

    private func shortDate(_ date: Date) -> String {
        date.formatted(
            .dateTime
                .month(.defaultDigits)
                .day()
                .locale(language.locale)
        )
    }

    private func barStyle(for d: DailyUsage) -> Color {
        let isToday = Calendar.current.isDateInToday(d.day)
        let isHovered = hovered?.day == d.day
        if isHovered { return agent.lineColor }
        if hovered != nil { return agent.color.opacity(0.25) }
        return isToday ? agent.lineColor : agent.color.opacity(0.45)
    }
}

// MARK: - 30-day heatmap

/// Week-aligned intensity grid (Itsycal / GitHub-contributions idiom):
/// each cell tinted by that day's dominant agent, 4 intensity steps by
/// total volume. Reads "which weeks belonged to which agent" at a glance.
struct UsageHeatmap: View {
    @Environment(\.appLanguage) private var language

    let daily: [DailyUsage]
    @State private var hovered: HeatDay?

    struct HeatDay: Identifiable, Equatable {
        let id: Date
        let total: Int
        let dominant: AgentKind?
    }

    private var weeks: [[HeatDay?]] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: Date())
        var byDay: [Date: (total: Int, top: (AgentKind, Int)?)] = [:]
        for d in daily {
            var e = byDay[d.day] ?? (0, nil)
            e.total += d.totalTokens
            if d.totalTokens > (e.top?.1 ?? 0) { e.top = (d.agent, d.totalTokens) }
            byDay[d.day] = e
        }
        // 5 rows × 7 columns, last row ends today, weeks start on Monday.
        let weekday = cal.component(.weekday, from: today) // 1 = Sunday
        let daysFromMonday = (weekday + 5) % 7
        var rows: [[HeatDay?]] = []
        for w in (0..<5).reversed() {
            var row: [HeatDay?] = []
            for d in 0..<7 {
                let offset = -(daysFromMonday + w * 7) + d
                guard let day = cal.date(byAdding: .day, value: offset, to: today), day <= today else {
                    row.append(nil)
                    continue
                }
                let e = byDay[day]
                row.append(HeatDay(id: day, total: e?.total ?? 0, dominant: e?.top?.0))
            }
            rows.append(row)
        }
        return rows
    }

    /// The four rendered opacity steps, shared by cells and the legend.
    private static let steps: [Double] = [0.18, 0.35, 0.6, 0.95]

    var body: some View {
        // weeks is O(daily) date math — evaluate once, not per cell.
        let rows = weeks
        let maxTotal = max(rows.flatMap { $0 }.compactMap { $0?.total }.max() ?? 1, 1)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                MicroHeader(language.text("stats.heatmap"))
                if let h = hovered {
                    Text("\(shortDate(h.id)) · \(h.total.tokenAbbreviated)\(h.dominant.map { " · \($0.displayName)" } ?? "")")
                        .font(.system(size: 9, weight: .medium, design: .default))
                        .monospacedDigit()
                        .foregroundStyle(h.dominant?.lineColor ?? .secondary)
                        .transition(.opacity)
                }
            }

            HStack(spacing: 4) {
                ForEach(
                    ["weekday.mon", "weekday.tue", "weekday.wed", "weekday.thu",
                     "weekday.fri", "weekday.sat", "weekday.sun"],
                    id: \.self
                ) { key in
                    Text(language.text(key))
                        .font(.system(size: 8))
                        .foregroundStyle(Theme.textSecondary)
                        .frame(maxWidth: .infinity)
                }
            }
            .accessibilityHidden(true)

            VStack(spacing: 4) {
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    HStack(spacing: 4) {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, day in
                            cell(day, maxTotal: maxTotal)
                                .frame(maxWidth: .infinity)
                                .frame(height: 22)
                        }
                    }
                }
            }

            // Legend mirrors the real cell rendering: zero well + 4 steps.
            HStack(spacing: 4) {
                Text(language.text("stats.less")).font(.system(size: 8)).foregroundStyle(Theme.textTertiary)
                RoundedRectangle(cornerRadius: 2, style: .continuous)
                    .fill(Surface.inset)
                    .frame(width: 14, height: 8)
                ForEach(Self.steps, id: \.self) { level in
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(Theme.textPrimary.opacity(level))
                        .frame(width: 14, height: 8)
                }
                Text(language.text("stats.more")).font(.system(size: 8)).foregroundStyle(Theme.textTertiary)
                Spacer()
            }
            .accessibilityHidden(true)
        }
        .animation(.easeOut(duration: 0.12), value: hovered)
    }

    @ViewBuilder
    private func cell(_ day: HeatDay?, maxTotal: Int) -> some View {
        if let day {
            let intensity = intensityStep(day.total, maxTotal: maxTotal)
            let base = day.dominant?.color ?? Color.primary
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(day.total == 0 ? AnyShapeStyle(Surface.inset) : AnyShapeStyle(base.opacity(intensity)))
                .overlay {
                    if Calendar.current.isDateInToday(day.id) {
                        RoundedRectangle(cornerRadius: 4, style: .continuous)
                            .strokeBorder(Theme.textPrimary.opacity(0.4), lineWidth: 1)
                    }
                }
                .onHover { inside in
                    hovered = inside ? day : (hovered == day ? nil : hovered)
                }
                // Click = hover for keyboard/tap access to the value.
                .onTapGesture { hovered = day }
                .accessibilityElement()
                .accessibilityLabel(
                    language.format(
                        "heatmap.a11y",
                        shortDate(day.id),
                        day.total.tokenAbbreviated,
                        day.dominant.map {
                            language.format("heatmap.dominant", $0.displayName)
                        } ?? ""
                    )
                )
        } else {
            Color.clear
        }
    }

    /// 4 discrete steps — smooth mapping reads as noise at this size.
    private func intensityStep(_ total: Int, maxTotal: Int) -> Double {
        guard total > 0 else { return 0 }
        let f = Double(total) / Double(maxTotal)
        if f > 0.6 { return Self.steps[3] }
        if f > 0.25 { return Self.steps[2] }
        if f > 0.08 { return Self.steps[1] }
        return Self.steps[0]
    }

    private func shortDate(_ date: Date) -> String {
        date.formatted(
            .dateTime
                .month(.defaultDigits)
                .day()
                .locale(language.locale)
        )
    }
}
