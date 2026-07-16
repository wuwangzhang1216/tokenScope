import SwiftUI
import Charts

struct NowTab: View {
    @EnvironmentObject private var state: AppState
    var onShowStats: (() -> Void)?
    /// Groups the user drilled into (by group id), overriding the density mode.
    @State private var expanded: Set<String> = []
    /// Overview = every task compressed to one row; detail = full cards.
    @AppStorage("ts.monitor.overview") private var overview = false
    /// How the task list is ordered. `recent` is stable (start time); the
    /// value-based modes reorder as numbers change, but only on user opt-in.
    @AppStorage("ts.monitor.sort") private var sortRaw = MonitorSort.recent.rawValue
    private var sort: MonitorSort { MonitorSort(rawValue: sortRaw) ?? .recent }

    /// Active tasks grouped by Codex fan-out: a parent rollout and its subagent
    /// rollouts collapse into one group. Non-Codex tasks are their own group.
    private var groups: [TaskGroup] {
        var byKey: [String: [ActiveTask]] = [:]
        for t in state.activeTasks {
            let key: String
            if t.summary.agent == .codex {
                key = "codex:" + (t.summary.parentSessionId ?? t.summary.sessionId)
            } else {
                key = t.summary.filePath
            }
            byKey[key, default: []].append(t)
        }
        let built = byKey.map { key, members in
            let sorted = members.sorted {
                // Parent (母) first, then subagents by start time.
                if $0.summary.isSubagent != $1.summary.isSubagent {
                    return !$0.summary.isSubagent
                }
                return ($0.summary.firstTimestamp ?? $0.summary.fileMtime)
                    < ($1.summary.firstTimestamp ?? $1.summary.fileMtime)
            }
            return TaskGroup(id: key, members: sorted)
        }
        return sortGroups(built)
    }

    /// Every mode breaks ties by group id so equal keys never swap places.
    private func sortGroups(_ gs: [TaskGroup]) -> [TaskGroup] {
        func by<T: Comparable>(_ key: (TaskGroup) -> T) -> [TaskGroup] {
            gs.sorted { a, b in
                let ka = key(a), kb = key(b)
                return ka != kb ? ka > kb : a.id < b.id
            }
        }
        switch sort {
        case .recent:  return by { $0.startTime }
        case .tokens:  return by { $0.totalTokens }
        case .burn:    return by { $0.totalBurn }
        case .context: return by { $0.maxContext ?? -1 }
        }
    }

    var body: some View {
        ScrollViewReader { demoScrollProxy in
        ScrollView {
            VStack(spacing: 8) {
                Color.clear.frame(height: 0).id("demo.top")
                if state.activeTasks.isEmpty && state.completions.isEmpty {
                    emptyState
                } else {
                    if !state.activeTasks.isEmpty {
                        densityHeader
                    }
                    ForEach(Array(groups.enumerated()), id: \.element.id) { i, group in
                        groupView(group, index: i)
                    }
                    ForEach(state.completions) { notice in
                        CompletionCard(notice: notice)
                            .transition(.move(edge: .bottom).combined(with: .opacity))
                    }
                }
                Color.clear.frame(height: 0).id("demo.bot")
            }
            .padding(12)
            .animation(Motion.layout, value: state.activeTasks.map(\.id))
            .animation(Motion.layout, value: state.completions)
            .animation(Motion.layout, value: expanded)
            .animation(Motion.pop, value: overview)
            .animation(Motion.layout, value: sortRaw)
            // Demo choreography only; inert unless --demo. See DemoMode.swift.
            // This is the "click a card open" beat — the app's own layout
            // animation, driven from the script instead of from a mouse.
            .onReceive(NotificationCenter.default.publisher(for: Demo.setExpandedIndex)) { n in
                let g = groups
                withAnimation(Motion.layout) {
                    if let i = n.object as? Int, g.indices.contains(i) {
                        expanded = [g[i].id]
                    } else {
                        expanded = []
                    }
                }
            }
        }
        // Demo scroll: the film needs to SHOW the list scrolling, and no robot
        // can reach a menu-bar app — so the scroll is driven, using the view's
        // own smooth scroll-to.
        .onReceive(NotificationCenter.default.publisher(for: Demo.scrollNow)) { n in
            let top = (n.object as? String) == "top"
            withAnimation(.easeInOut(duration: 1.4)) {
                demoScrollProxy.scrollTo(top ? "demo.top" : "demo.bot", anchor: top ? .top : .bottom)
            }
        }
        }
    }

    // MARK: Density toggle

    private var densityHeader: some View {
        HStack(spacing: 8) {
            sortMenu
            Spacer()
            HStack(spacing: 2) {
                densityButton(value: true, icon: "list.bullet", label: "概览")
                densityButton(value: false, icon: "rectangle.grid.1x2", label: "详情")
            }
            .padding(2)
            .frame(height: Metrics.control)
            .background(Surface.inset, in: Capsule())
        }
        .padding(.bottom, 2)
    }

    private var sortMenu: some View {
        Menu {
            Picker("排序方式", selection: $sortRaw) {
                ForEach(MonitorSort.allCases, id: \.self) { m in
                    Label(m.label, systemImage: m.icon).tag(m.rawValue)
                }
            }
            .pickerStyle(.inline)
        } label: {
            MenuCapsule(icon: "arrow.up.arrow.down", value: sort.label)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
    }

    private func densityButton(value: Bool, icon: String, label: String) -> some View {
        let selected = overview == value
        return Button {
            withAnimation(Motion.pop) { overview = value }
        } label: {
            HStack(spacing: 3) {
                Image(systemName: icon).font(.system(size: 9))
                Text(label).font(.system(size: 10.5, weight: selected ? .semibold : .regular))
            }
            .foregroundStyle(selected ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            .padding(.horizontal, 9)
            .padding(.vertical, 3.5)
            .background { if selected { Capsule().fill(Surface.raised) } }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? [.isSelected] : [])
    }

    // MARK: Group rendering

    /// A group shows its full card when the user drilled into it, or in detail
    /// mode (except a lone idle task, which stays a summary row).
    private func showFull(_ group: TaskGroup) -> Bool {
        if expanded.contains(group.id) { return true }
        if overview { return false }
        if group.members.count == 1, group.members[0].isIdle { return false }
        return true
    }

    @ViewBuilder
    private func groupView(_ group: TaskGroup, index: Int) -> some View {
        if showFull(group) {
            let card = fullCard(group)
            // In overview, a full card is one the user expanded — tap to collapse.
            if overview {
                Button { toggle(group.id) } label: { card }
                    .buttonStyle(.plain)
                    .accessibilityHint("收起为摘要行")
                    .staggeredAppear(index: index)
            } else {
                card.staggeredAppear(index: index)
            }
        } else {
            Button { toggle(group.id) } label: {
                if group.isSquad {
                    CompactSquadRow(group: group)
                } else {
                    CompactTaskRow(task: group.members[0])
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint("展开为完整卡片")
            .staggeredAppear(index: index)
        }
    }

    @ViewBuilder
    private func fullCard(_ group: TaskGroup) -> some View {
        if group.isSquad {
            SquadCard(group: group)
        } else {
            ActiveTaskCard(task: group.members[0])
        }
    }

    private func toggle(_ id: String) {
        withAnimation(Motion.layout) {
            if expanded.contains(id) { expanded.remove(id) } else { expanded.insert(id) }
        }
    }

    private var emptyState: some View {
        EmptyState(
            icon: "moon.zzz",
            title: "没有正在运行的 agent",
            subtitle: "启动 Claude Code 或 Codex 后,这里会实时显示消耗与预测",
            actionLabel: "今日已消耗 \(state.todayTokens.tokenAbbreviated) tokens · 查看统计 →",
            action: onShowStats
        )
        .padding(.top, 40)
    }
}

extension ActiveTask {
    /// Process alive but no writes recently — session open, model not generating.
    var isIdle: Bool {
        Date().timeIntervalSince(summary.fileMtime) > UsageStore.activeWindow
    }
}

// MARK: - Squad card (Codex fan-out)

/// Ordering for the monitor task list.
enum MonitorSort: String, CaseIterable {
    case recent, tokens, burn, context

    var label: String {
        switch self {
        case .recent: return "最近"
        case .tokens: return "消耗"
        case .burn: return "速率"
        case .context: return "上下文"
        }
    }

    var icon: String {
        switch self {
        case .recent: return "clock"
        case .tokens: return "flame"
        case .burn: return "bolt"
        case .context: return "circle.lefthalf.filled"
        }
    }
}

/// A parent Codex rollout plus its subagent rollouts, or a lone task.
struct TaskGroup: Identifiable {
    let id: String
    let members: [ActiveTask]
    var isSquad: Bool { members.count > 1 }

    /// Stable inception time of the whole task — the earliest member start.
    var startTime: Date {
        members.compactMap { $0.summary.firstTimestamp ?? $0.summary.fileMtime }.min() ?? .distantPast
    }
    var totalTokens: Int { members.reduce(0) { $0 + $1.summary.totalTokens } }
    var totalBurn: Double { members.compactMap(\.burnRate).reduce(0, +) }
    var maxContext: Double? {
        members.compactMap { m in
            guard let c = m.summary.contextTokens, let w = m.summary.contextWindow, w > 0
            else { return nil }
            return min(1.0, Double(c) / Double(w))
        }.max()
    }
}

/// One card for a whole fan-out: task shown once, aggregate consumption on top,
/// one row per agent (母 coordinator + 子 subagents) below.
struct SquadCard: View {
    let group: TaskGroup

    private var agent: AgentKind { group.members.first?.summary.agent ?? .codex }
    private var parent: ActiveTask? { group.members.first { !$0.summary.isSubagent } }
    private var lead: SessionSummary { (parent ?? group.members.first!).summary }
    private var anyLive: Bool { group.members.contains { !$0.isIdle } }

    private var totalTokens: Int { group.members.reduce(0) { $0 + $1.summary.totalTokens } }
    private var totalBurn: Double { group.members.compactMap(\.burnRate).reduce(0, +) }
    private var aggP50: Int { group.members.compactMap { $0.prediction?.p50 }.reduce(0, +) }
    private var aggP90: Int { group.members.compactMap { $0.prediction?.p90 }.reduce(0, +) }

    var body: some View {
        GlassCard(tint: agent.color, rim: anyLive ? agent.color : nil) {
            VStack(alignment: .leading, spacing: 10) {
                header
                if !lead.title.isEmpty {
                    Text(lead.title)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                aggregateRow
                if aggP90 > totalTokens {
                    squadBar
                }
                Rectangle().fill(Surface.hairline).frame(height: 0.5)
                VStack(spacing: 8) {
                    ForEach(Array(group.members.enumerated()), id: \.element.id) { idx, m in
                        SquadMemberRow(task: m, index: idx + 1, agent: agent)
                    }
                }
            }
        }
        .accessibilityElement(children: .contain)
    }

    private var header: some View {
        HStack(spacing: 6) {
            if anyLive {
                PingDot(color: agent.lineColor)
            } else {
                Circle().fill(.tertiary).frame(width: 6, height: 6)
            }
            Text(lead.projectName)
                .font(.system(size: 13, weight: .semibold))
                .tracking(-0.3)
                .lineLimit(1)
            Spacer()
            AgentChip(agent: agent)
        }
    }

    private var aggregateRow: some View {
        HStack(alignment: .lastTextBaseline, spacing: 10) {
            // No label: the "N agent" chip and the member rows below already
            // say this number is the squad's sum.
            MetricNumber(value: totalTokens, size: 28, unit: "tokens")
            Spacer()
            if totalBurn > 0 {
                Chip(text: "\(Int(totalBurn).tokenAbbreviated)/m", tint: agent.lineColor)
            }
            HStack(spacing: 3) {
                Image(systemName: "person.2.fill").font(.system(size: 9))
                Text("\(group.members.count) agent")
                    .font(.system(size: 11, weight: .medium, design: .rounded))
                    .monospacedDigit()
            }
            .foregroundStyle(.secondary)
        }
    }

    private var squadBar: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let scale = Double(max(aggP90, 1))
            let x = { (v: Int) in w * min(1, Double(v) / scale) }
            ZStack(alignment: .leading) {
                Capsule().fill(Surface.inset)
                Capsule().fill(agent.color.opacity(0.3)).frame(width: max(0, x(aggP90)))
                Capsule()
                    .fill(.linearGradient(colors: [agent.color.opacity(0.75), agent.lineColor],
                                          startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(3, x(totalTokens)))
                    .animation(Motion.value, value: totalTokens)
                Rectangle().fill(.primary.opacity(0.6)).frame(width: 1.5)
                    .offset(x: max(0, x(aggP50) - 0.75))
            }
        }
        .frame(height: 6)
        .accessibilityLabel("编队预计最终 \(aggP50.tokenAbbreviated)")
    }
}

/// One agent inside a squad: role marker, id, tokens, burn, mini sparkline.
struct SquadMemberRow: View {
    let task: ActiveTask
    /// 1-based index among subagents, for the fallback label.
    let index: Int
    let agent: AgentKind

    private var s: SessionSummary { task.summary }
    private var isParent: Bool { !s.isSubagent }

    private var label: String {
        if isParent { return "母 · 协调" }
        if let role = s.agentRole, !role.isEmpty { return "子 · \(role)" }
        return "子 agent \(index)"
    }

    var body: some View {
        HStack(spacing: 8) {
            if task.isIdle {
                Circle().fill(.tertiary).frame(width: 6, height: 6)
            } else {
                Circle().fill(agent.lineColor).frame(width: 6, height: 6)
            }
            HStack(spacing: 4) {
                Image(systemName: isParent ? "crown.fill" : "arrow.turn.down.right")
                    .font(.system(size: isParent ? 9 : 10))
                    .foregroundStyle(isParent ? AnyShapeStyle(agent.lineColor) : AnyShapeStyle(.tertiary))
                Text(label)
                    .font(.system(size: 11, weight: isParent ? .semibold : .regular))
                    .lineLimit(1)
            }
            .frame(width: 88, alignment: .leading)
            Text(String(s.sessionId.suffix(10)))
                .font(.system(size: 9, design: .monospaced))
                .foregroundStyle(.quaternary)
                .lineLimit(1)
            Spacer()
            Text(s.totalTokens.tokenAbbreviated)
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            Text(task.burnRate.map { "\(Int($0).tokenAbbreviated)/m" } ?? "")
                .font(.system(size: 9, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.tertiary)
                .frame(width: 58, alignment: .trailing)
            if task.curve.count >= 3 {
                Sparkline(curve: task.curve, agent: agent, live: !task.isIdle)
                    .frame(width: 40, height: 14)
            } else {
                Color.clear.frame(width: 40, height: 14)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(label),已消耗 \(s.totalTokens.tokenAbbreviated)")
    }
}

// MARK: - Idle summary row

/// Overview row for a single task (running or idle): one line with project,
/// context %, tokens, burn. Tapping expands it to the full card.
struct CompactTaskRow: View {
    let task: ActiveTask
    private var s: SessionSummary { task.summary }
    private var agent: AgentKind { s.agent }

    var body: some View {
        HStack(spacing: 9) {
            Circle()
                .fill(task.isIdle ? AnyShapeStyle(.tertiary) : AnyShapeStyle(agent.lineColor))
                .frame(width: 6, height: 6)
            Text(s.projectName)
                .font(.system(size: 12.5, weight: .medium))
                .lineLimit(1)
            Spacer(minLength: 8)
            if let ctx = s.contextTokens, let w = s.contextWindow, w > 0 {
                MiniContextRing(fraction: min(1.0, Double(ctx) / Double(w)))
            }
            Text(s.totalTokens.tokenAbbreviated)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            if let r = task.burnRate, r > 0 {
                Text("\(Int(r).tokenAbbreviated)/m")
                    .font(.system(size: 9, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(agent.lineColor)
                    .frame(width: 58, alignment: .trailing)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Surface.inset, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(Surface.hairline, lineWidth: 0.5)
        }
        .opacity(task.isIdle ? 0.55 : 1)
        .contentShape(Rectangle())
        .hoverHighlight()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(s.projectName),\(task.isIdle ? "空闲" : "运行中"),已消耗 \(s.totalTokens.tokenAbbreviated)")
    }
}

/// Overview row for a whole Codex fan-out: project, N-agent badge, aggregate
/// tokens and burn. Tapping expands it to the full squad card.
struct CompactSquadRow: View {
    let group: TaskGroup

    private var agent: AgentKind { group.members.first?.summary.agent ?? .codex }
    private var lead: SessionSummary {
        (group.members.first { !$0.summary.isSubagent } ?? group.members.first!).summary
    }
    private var anyLive: Bool { group.members.contains { !$0.isIdle } }
    private var totalTokens: Int { group.members.reduce(0) { $0 + $1.summary.totalTokens } }
    private var totalBurn: Double { group.members.compactMap(\.burnRate).reduce(0, +) }

    /// Highest context fill across the squad — the agent closest to its limit
    /// is the real warning; nil if no member reports context yet.
    private var maxContextFraction: Double? {
        group.members.compactMap { m -> Double? in
            guard let ctx = m.summary.contextTokens, let w = m.summary.contextWindow, w > 0
            else { return nil }
            return min(1.0, Double(ctx) / Double(w))
        }.max()
    }

    var body: some View {
        HStack(spacing: 9) {
            Circle()
                .fill(anyLive ? AnyShapeStyle(agent.lineColor) : AnyShapeStyle(.tertiary))
                .frame(width: 6, height: 6)
            Text(lead.projectName)
                .font(.system(size: 12.5, weight: .medium))
                .lineLimit(1)
            HStack(spacing: 2) {
                Image(systemName: "person.2.fill").font(.system(size: 7))
                Text("\(group.members.count)")
                    .font(.system(size: 8, weight: .semibold, design: .rounded)).monospacedDigit()
            }
            .foregroundStyle(agent.lineColor)
            .padding(.horizontal, 4)
            .padding(.vertical, 1.5)
            .background(agent.color.opacity(0.14), in: Capsule())
            .fixedSize()
            Spacer(minLength: 8)
            if let f = maxContextFraction {
                MiniContextRing(fraction: f)
                    .accessibilityLabel("编队最高上下文 \(Int(f * 100))%")
            }
            Text(totalTokens.tokenAbbreviated)
                .font(.system(size: 12, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            if totalBurn > 0 {
                Text("\(Int(totalBurn).tokenAbbreviated)/m")
                    .font(.system(size: 9, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(agent.lineColor)
                    .frame(width: 58, alignment: .trailing)
            }
            Image(systemName: "chevron.right")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(Surface.inset, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .strokeBorder(agent.color.opacity(0.25), lineWidth: 0.5)
        }
        .contentShape(Rectangle())
        .hoverHighlight()
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(lead.projectName),编队 \(group.members.count) 个 agent,共消耗 \(totalTokens.tokenAbbreviated)")
    }
}

// MARK: - Completion notice

/// "It finished" moment: agent-colored check, final cost, prediction verdict.
struct CompletionCard: View {
    @EnvironmentObject private var state: AppState
    let notice: CompletionNotice

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 14))
                .foregroundStyle(notice.summary.agent.lineColor)
            VStack(alignment: .leading, spacing: 1) {
                Text("\(notice.summary.projectName) 完成")
                    .font(.system(size: 12, weight: .medium))
                    .lineLimit(1)
                HStack(spacing: 4) {
                    Text(notice.summary.totalTokens.tokenAbbreviated + " tokens")
                    if let u = notice.underP50 {
                        Text("· 低于预测 \(Int(u * 100))%")
                    }
                }
                .font(.system(size: 10, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.secondary)
            }
            Spacer()
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Surface.card, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(notice.summary.agent.color.opacity(0.3), lineWidth: 1)
        }
        .task {
            // A cancelled sleep (tab switch, scroll-out) must not dismiss —
            // the notice belongs to AppState, not to this view's lifetime.
            do { try await Task.sleep(nanoseconds: 8_000_000_000) } catch { return }
            withAnimation(Motion.layout) { state.dismissCompletion(notice.id) }
        }
    }
}

// MARK: - Active task card

struct ActiveTaskCard: View {
    let task: ActiveTask

    private var s: SessionSummary { task.summary }
    private var agent: AgentKind { s.agent }
    /// Stagger ping phase per card so multiple cards never strobe in sync.
    private var pingPhase: Double {
        Double(abs(s.filePath.hashValue) % 2000) / 1000.0
    }

    var body: some View {
        GlassCard(tint: agent.color, rim: task.isIdle ? nil : agent.color) {
            VStack(alignment: .leading, spacing: 10) {
                headerRow
                if !s.title.isEmpty {
                    Text(s.title)
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
                metricsRow
                if task.curve.count >= 3 {
                    Sparkline(curve: task.curve, agent: agent, live: !task.isIdle)
                        .frame(height: 28)
                }
                if let p = task.prediction {
                    PredictionBand(current: s.totalTokens, prediction: p,
                                   agent: agent, burnRate: task.burnRate)
                }
            }
        }
    }

    private var headerRow: some View {
        HStack(spacing: 6) {
            if task.isIdle {
                Circle().fill(.tertiary).frame(width: 6, height: 6)
                    .accessibilityHidden(true)
            } else {
                PingDot(color: agent.lineColor, phase: pingPhase)
            }
            Text(s.projectName)
                .font(.system(size: 13, weight: .semibold))
                .tracking(-0.3)
                .lineLimit(1)
            Spacer()
            // Duration is static metadata, not a live metric — it sits up here
            // so the metrics row keeps room for the headline number.
            if let d = s.duration {
                Text(d.compactDuration)
                    .font(.system(size: 10, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.tertiary)
            }
            AgentChip(agent: agent)
        }
        // Running/idle is otherwise graphics-only — say it out loud.
        .accessibilityElement(children: .combine)
        .accessibilityValue(task.isIdle ? "空闲" : "运行中")
    }

    private var metricsRow: some View {
        HStack(alignment: .lastTextBaseline, spacing: 10) {
            // No label above the number: "tokens" is right there, and a live
            // task card has nothing else it could be counting.
            MetricNumber(value: s.totalTokens, size: 30, unit: "tokens")
            Spacer()
            if let rate = task.burnRate, rate > 0 {
                // The arrow means accelerating/decelerating — a real trend.
                // It is never used to decorate the rate itself; "/m" says that.
                Chip(text: "\(Int(rate).tokenAbbreviated)/m",
                     tint: agent.lineColor,
                     icon: task.accelerating.map { $0 ? "arrow.up.right" : "arrow.down.right" })
            }
            if let ctx = s.contextTokens, let w = s.contextWindow, w > 0 {
                contextGauge(fraction: min(1.0, Double(ctx) / Double(w)))
            }
        }
    }

    /// Context fill as the same ring the overview rows use, plus the exact
    /// percentage — a full-width bar competed with the prediction band below.
    private func contextGauge(fraction f: Double) -> some View {
        HStack(spacing: 4) {
            MiniContextRing(fraction: f, size: 13)
            Text("\(Int(f * 100))%")
                .font(.system(size: 11, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(f >= 0.85 ? AnyShapeStyle(Thermal.red)
                                 : f >= 0.7 ? AnyShapeStyle(Thermal.amber)
                                 : AnyShapeStyle(.secondary))
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("上下文 \(Int(f * 100))%")
    }
}

extension ActiveTask {
    /// Is the recent burn faster than the stretch before it?
    /// nil while there's too little data to claim a direction either way.
    var accelerating: Bool? {
        let live = Array(curve.dropFirst())
        guard live.count >= 6 else { return nil }
        let half = live.count / 2
        func rate(_ pts: ArraySlice<UsagePoint>) -> Double {
            guard let f = pts.first, let l = pts.last, l.time > f.time else { return 0 }
            return Double(l.totalTokens - f.totalTokens) / l.time.timeIntervalSince(f.time)
        }
        return rate(live.suffix(half)) >= rate(live.prefix(half))
    }
}

// MARK: - Sparkline

/// 28pt naked sparkline: agent line + gradient fill, no axes, no frame, no
/// markers except a glowing endpoint. Monotone interpolation — cumulative
/// series must never overshoot into a fake dip.
struct Sparkline: View {
    let curve: [UsagePoint]
    let agent: AgentKind
    let live: Bool

    /// Long sessions accumulate hundreds of points; 28pt of height can't
    /// show more than ~120 anyway, so resample before building marks.
    private var points: [UsagePoint] {
        guard curve.count > 120 else { return curve }
        let step = Double(curve.count - 1) / 119
        return (0..<120).map { curve[Int((Double($0) * step).rounded())] }
    }

    var body: some View {
        // Domain starts at the curve minimum so the live delta is visible;
        // from zero, a session with a large backlog renders as a solid block.
        let pts = points
        let lo = pts.map(\.totalTokens).min() ?? 0
        let hi = max(pts.map(\.totalTokens).max() ?? 1, lo + 1)
        let pad = max(1, (hi - lo) / 8)
        Chart {
            ForEach(pts, id: \.time) { point in
                AreaMark(
                    x: .value("时间", point.time),
                    yStart: .value("base", lo - pad),
                    yEnd: .value("tokens", point.totalTokens)
                )
                .interpolationMethod(.monotone)
                .foregroundStyle(.linearGradient(
                    colors: [agent.color.opacity(0.22), .clear],
                    startPoint: .top, endPoint: .bottom))
                LineMark(x: .value("时间", point.time), y: .value("tokens", point.totalTokens))
                    .interpolationMethod(.monotone)
                    .foregroundStyle(agent.lineColor)
                    .lineStyle(.init(lineWidth: 1.5, lineCap: .round))
            }
            if let last = pts.last {
                PointMark(x: .value("时间", last.time), y: .value("tokens", last.totalTokens))
                    .symbol {
                        Circle()
                            .fill(agent.lineColor)
                            .frame(width: 4, height: 4)
                            .shadow(color: live ? agent.lineColor.opacity(0.8) : .clear, radius: 3)
                    }
            }
        }
        .chartYScale(domain: (lo - pad)...(hi + pad))
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        // Shape-only decoration; the number above already carries the value.
        .accessibilityHidden(true)
    }
}

// MARK: - Prediction band

/// Single range band, P90 as full scale: solid agent fill to current,
/// 35% to P50, 15% to P90, tick marks at both quantiles. The uncertainty
/// lives in discrete opacity steps, not a lying gradient.
struct PredictionBand: View {
    let current: Int
    let prediction: Prediction
    let agent: AgentKind
    let burnRate: Double?

    private var overP50: Bool { current > prediction.p50 }

    /// Minutes until P50 at the current burn, when still below it.
    private var eta: String? {
        guard let rate = burnRate, rate > 60, current < prediction.p50 else { return nil }
        let mins = Double(prediction.p50 - current) / rate
        guard mins >= 1, mins < 600 else { return nil }
        return mins < 60 ? "~\(Int(mins))m" : "~\(Int(mins / 60))h\(Int(mins) % 60 == 0 ? "" : " \(Int(mins) % 60)m")"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            GeometryReader { geo in
                let w = geo.size.width
                let scale = Double(max(prediction.p90, 1))
                let x = { (v: Int) in w * min(1, Double(v) / scale) }
                ZStack(alignment: .leading) {
                    Capsule().fill(Surface.inset)
                    // P50 → P90: faint identity
                    Capsule()
                        .fill(agent.color.opacity(0.15))
                        .frame(width: max(0, x(prediction.p90)))
                    // current → P50: soft identity
                    Capsule()
                        .fill(agent.color.opacity(0.35))
                        .frame(width: max(0, x(prediction.p50)))
                    // consumed: solid
                    Capsule()
                        .fill(.linearGradient(
                            colors: [agent.color.opacity(0.75), agent.lineColor],
                            startPoint: .leading, endPoint: .trailing))
                        .frame(width: max(3, x(current)))
                        .animation(Motion.value, value: current)
                    tick(at: x(prediction.p50), color: overP50 ? Thermal.amber : .primary.opacity(0.7))
                    tick(at: x(prediction.p90), color: .primary.opacity(0.3))
                }
            }
            .frame(height: 6)

            HStack(spacing: 0) {
                Text("预计 ")
                    .foregroundStyle(.tertiary)
                Text(prediction.p50.tokenAbbreviated)
                    .fontWeight(.semibold)
                    .foregroundStyle(overP50 ? Thermal.amber : .secondary)
                Text("  悲观 ")
                    .foregroundStyle(.tertiary)
                Text(prediction.p90.tokenAbbreviated)
                    .foregroundStyle(current > prediction.p90 ? Thermal.red : .secondary)
                if let eta {
                    Text("  \(eta)")
                        .foregroundStyle(.tertiary)
                }
                Spacer()
                if prediction.sampleCount == 0 {
                    Text("超出历史范围")
                        .foregroundStyle(.tertiary)
                }
            }
            .font(.system(size: 9, design: .rounded))
            .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }

    private func tick(at x: CGFloat, color: Color) -> some View {
        Rectangle()
            .fill(color)
            .frame(width: 1.5, height: 6)
            .offset(x: max(0, x - 0.75))
    }
}

// MARK: - Context bar

