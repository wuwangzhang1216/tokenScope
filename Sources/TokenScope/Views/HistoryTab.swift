import SwiftUI

struct HistoryTab: View {
    @EnvironmentObject private var state: AppState
    @Environment(\.appLanguage) private var language
    /// TS_SEARCH seeds the query so `--render` can exercise the non-empty field
    /// (clear button showing) — the state where its height bug lived unseen.
    @State private var search = ProcessInfo.processInfo.environment["TS_SEARCH"] ?? ""
    @State private var agentFilter: AgentKind?
    @State private var selected: SessionSummary?
    @FocusState private var searchFocused: Bool

    private var filtered: [SessionSummary] {
        let parents = parentIds
        return state.sessions.filter { s in
            if let f = agentFilter, s.agent != f { return false }
            // Empty stubs stay hidden whether or not a query is active.
            guard s.totalTokens > 0 || s.messageCount > 0 else { return false }
            // Fold Codex subagents into their parent row — but keep orphans
            // (parent not in the list) visible so nothing silently disappears.
            if s.isSubagent, let p = s.parentSessionId, parents.contains(p) { return false }
            if search.isEmpty { return true }
            return s.title.range(of: search, options: .caseInsensitive) != nil
                || s.projectName.range(of: search, options: .caseInsensitive) != nil
        }
    }

    /// Session ids of every non-subagent session (potential fan-out parents).
    private var parentIds: Set<String> {
        Set(state.sessions.lazy.filter { !$0.isSubagent }.map(\.sessionId))
    }

    /// parent session id -> number of subagent rollouts folded under it.
    private var subagentCounts: [String: Int] {
        var c: [String: Int] = [:]
        for s in state.sessions where s.isSubagent {
            if let p = s.parentSessionId { c[p, default: 0] += 1 }
        }
        return c
    }

    var body: some View {
        ZStack {
            listPane
            // Drill-in detail as an in-panel push, not a detached sheet —
            // the panel keeps one visual world.
            if let s = selected {
                SessionDetailView(session: s) {
                    withAnimation(Motion.layout) { selected = nil }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            }
        }
        .onAppear {
            // TS_OPEN_SESSION=1 lets --render verification capture the detail.
            if ProcessInfo.processInfo.environment["TS_OPEN_SESSION"] == "1", selected == nil {
                selected = state.sessions.first { $0.messageCount > 0 }
            }
        }
        // Demo choreography only; inert unless --demo. See DemoMode.swift.
        .onReceive(NotificationCenter.default.publisher(for: Demo.setSearch)) { n in
            withAnimation(Motion.layout) { search = (n.object as? String) ?? "" }
        }
        .onReceive(NotificationCenter.default.publisher(for: Demo.setSelected)) { n in
            withAnimation(Motion.layout) {
                if let i = n.object as? Int {
                    selected = filtered.indices.contains(i) ? filtered[i] : nil
                } else {
                    selected = nil
                }
            }
        }
    }

    private var listPane: some View {
        // Evaluated once per render — the filter walks every session.
        let list = filtered
        return VStack(spacing: 0) {
            VStack(spacing: 8) {
                searchField
                filterChips
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            ScrollViewReader { demoScrollProxy in
        ScrollView {
                let visible = Array(list.prefix(300))
                // Little Snitch idiom: each row's token count sits on a
                // proportional underlay — the list doubles as a bar chart.
                let maxTokens = max(visible.map(\.totalTokens).max() ?? 1, 1)
                let counts = subagentCounts
                LazyVStack(spacing: 2) {
                    Color.clear.frame(height: 0).id("demo.top")
                    if visible.isEmpty {
                        emptyResult
                    }
                    ForEach(Array(visible.enumerated()), id: \.element.id) { i, s in
                        Button {
                            withAnimation(Motion.layout) { selected = s }
                        } label: {
                            SessionRow(session: s,
                                       fraction: Double(s.totalTokens) / Double(maxTokens),
                                       subagentCount: counts[s.sessionId] ?? 0)
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .staggeredAppear(index: i, enabled: i < 8)
                    }
                    if list.count > 300 {
                        Text(language.format("history.limit", list.count))
                            .font(.system(size: 9))
                            .foregroundStyle(Theme.textTertiary)
                            .padding(.vertical, 6)
                    }
                    Color.clear.frame(height: 0).id("demo.bot")
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }
            .onReceive(NotificationCenter.default.publisher(for: Demo.scrollHistory)) { n in
                let top = (n.object as? String) == "top"
                withAnimation(.easeInOut(duration: 1.4)) {
                    demoScrollProxy.scrollTo(top ? "demo.top" : "demo.bot", anchor: top ? .top : .bottom)
                }
            }
            }
        }
    }

    private var searchField: some View {
        HStack(spacing: 5) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 10))
                .foregroundStyle(Theme.textTertiary)
            TextField(language.text("history.search.placeholder"), text: $search)
                .textFieldStyle(.plain)
                .font(.system(size: 11))
                .focused($searchFocused)
            if !search.isEmpty {
                Button {
                    search = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(Theme.textTertiary)
                        .frame(width: 22, height: 22)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(language.text("history.search.clear"))
            }
        }
        .padding(.horizontal, 9)
        // Pinned, not padded: the clear button is taller than the text, so a
        // height driven by the tallest child made the field — and the whole
        // list below it — jump the moment the user typed a character.
        .frame(height: Metrics.control)
        .background(Surface.control, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(
                    searchFocused ? Surface.hairlineStrong : Surface.hairline,
                    lineWidth: 0.5
                )
                .animation(.easeOut(duration: 0.2), value: searchFocused)
        }
    }

    private var filterChips: some View {
        HStack(spacing: 4) {
            FilterChip(label: language.text("history.filter.all"), tint: nil, selected: agentFilter == nil) {
                withAnimation(Motion.pop) { agentFilter = nil }
            }
            ForEach(AgentKind.allCases) { a in
                FilterChip(label: a.displayName, tint: a, selected: agentFilter == a) {
                    withAnimation(Motion.pop) { agentFilter = a }
                }
            }
            Spacer()
        }
    }

    private var emptyResult: some View {
        EmptyState(
            icon: "magnifyingglass",
            title: search.isEmpty
                ? language.text("history.empty")
                : language.format("history.no_match", search),
            actionLabel: (search.isEmpty && agentFilter == nil)
                ? nil
                : language.text("history.clear_filters"),
            action: {
                withAnimation(Motion.pop) {
                    search = ""
                    agentFilter = nil
                }
            }
        )
    }
}

/// Filter chip: neutral selection chrome with an optional agent identity dot.
struct FilterChip: View {
    let label: String
    let tint: AgentKind?
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 4) {
                if let tint {
                    Circle()
                        .fill(tint.lineColor)
                        .frame(width: 5, height: 5)
                }
                Text(label)
                    .font(.system(size: 10, weight: selected ? .semibold : .regular))
            }
                .foregroundStyle(
                    selected
                        ? AnyShapeStyle(Theme.textPrimary)
                        : AnyShapeStyle(Theme.textSecondary)
                )
                .padding(.horizontal, 9)
                .padding(.vertical, 4)
                .background(
                    selected ? Surface.control : .clear,
                    in: Capsule()
                )
                .overlay {
                    Capsule().strokeBorder(
                        selected ? Surface.strokeTop : Surface.hairline,
                        lineWidth: 0.5
                    )
                }
        }
        .buttonStyle(.plain)
    }
}

struct SessionRow: View {
    @Environment(\.appLanguage) private var language

    let session: SessionSummary
    /// Token volume relative to the largest visible row, for the underlay bar.
    var fraction: Double = 0
    /// Number of Codex subagents folded under this row (0 = not a fan-out parent).
    var subagentCount: Int = 0
    @State private var hovering = false

    var body: some View {
        HStack(spacing: 9) {
            // 3pt identity bar instead of a badge: color reads instantly,
            // costs no width.
            RoundedRectangle(cornerRadius: 1.5)
                .fill(session.agent.color)
                .frame(width: 3, height: 18)
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(session.displayTitle(in: language))
                        .font(.system(size: 11.5))
                        .lineLimit(1)
                    if subagentCount > 0 {
                        HStack(spacing: 2) {
                            Image(systemName: "person.2.fill").font(.system(size: 7))
                            Text("\(subagentCount)")
                                .font(.system(size: 8, weight: .semibold, design: .default))
                                .monospacedDigit()
                        }
                        .foregroundStyle(session.agent.lineColor)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1.5)
                        .background(session.agent.color.opacity(0.14), in: Capsule())
                        .fixedSize()
                        .help(
                            language.format(
                                "history.subagent_help",
                                language.subagentCount(subagentCount)
                            )
                        )
                    }
                }
                HStack(spacing: 4) {
                    Text(session.projectName)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                    Text("·")
                        .font(.system(size: 9))
                        .foregroundStyle(Theme.textTertiary)
                    Text(Self.relativeDate(session.lastTimestamp ?? session.fileMtime,
                                           language: language))
                        .font(.system(size: 9))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textTertiary)
                        .layoutPriority(1)
                }
            }
            Spacer()
            Text(session.totalTokens.tokenAbbreviated)
                .font(.system(size: 11, weight: .medium, design: .default))
                .monospacedDigit()
                .foregroundStyle(Theme.textSecondary)
            Image(systemName: "chevron.right")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
                .opacity(hovering ? 1 : 0)
                .offset(x: hovering ? 0 : -4)
                .animation(.easeOut(duration: 0.12), value: hovering)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 6)
        .frame(minHeight: 36)
        .background(alignment: .bottomTrailing) {
            // Proportional volume meter under the token count — the list
            // doubles as a bar chart at zero space cost.
            GeometryReader { geo in
                Capsule()
                    .fill(session.agent.color.opacity(0.35))
                    .frame(width: max(fraction > 0 ? 8 : 0, geo.size.width * fraction * 0.4), height: 2.5)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                    .padding(.trailing, 9)
                    .padding(.bottom, 3)
            }
        }
        .background(
            hovering ? Surface.raised : .clear,
            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
        )
        .animation(.easeOut(duration: 0.12), value: hovering)
        .onHover { hovering = $0 }
        .accessibilityElement(children: .combine)
    }

    private static let absFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MM-dd"
        return f
    }()

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    /// Relative inside 24h, day+time inside 7d, absolute beyond.
    static func relativeDate(_ d: Date, language: AppLanguage) -> String {
        let interval = Date().timeIntervalSince(d)
        if interval < 60 { return language.text("history.just_now") }
        if interval < 3600 {
            return language.format("history.minutes_ago", Int(interval / 60))
        }
        if interval < 86_400 {
            return language.format("history.hours_ago", Int(interval / 3600))
        }
        if interval < 7 * 86_400 {
            return language.format(
                "history.days_ago",
                Int(interval / 86_400),
                timeFormatter.string(from: d)
            )
        }
        return absFormatter.string(from: d)
    }
}
