import SwiftUI

/// In-panel session drill-in (replaces the detached system sheet): a back
/// bar, a token-composition analysis card, then the transcript. Presented
/// by HistoryTab as a push-style overlay.
struct SessionDetailView: View {
    let session: SessionSummary
    let onClose: () -> Void
    @Environment(\.appLanguage) private var language
    @State private var messages: [ChatMessage] = []
    @State private var loading = true

    var body: some View {
        VStack(spacing: 0) {
            topBar
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
            Rectangle().fill(Surface.hairline).frame(height: 0.5)

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    analysisCard
                    transcript
                }
                .padding(12)
            }
        }
        .foregroundStyle(Theme.textPrimary)
        .background(Surface.canvas)
        .task {
            let s = session
            let result = await Task.detached(priority: .userInitiated) {
                ConversationLoader.load(s)
            }.value
            messages = result
            loading = false
        }
    }

    // MARK: Top bar

    private var topBar: some View {
        HStack(spacing: 8) {
            Button(action: onClose) {
                HStack(spacing: 3) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10, weight: .semibold))
                    Text(language.text("conversation.back"))
                        .font(.system(size: 11))
                }
                .foregroundStyle(Theme.textSecondary)
                .padding(.vertical, 6)
                .padding(.trailing, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(language.text("conversation.back.a11y"))

            Spacer()
            Text(session.projectName)
                .font(.system(size: 12, weight: .semibold))
                .tracking(-0.3)
                .lineLimit(1)
            Spacer()
            AgentChip(agent: session.agent)
        }
    }

    // MARK: Analysis

    private var analysisCard: some View {
        GlassCard(tint: session.agent.color) {
            VStack(alignment: .leading, spacing: 10) {
                Text(session.displayTitle(in: language))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(2)

                HStack(alignment: .lastTextBaseline, spacing: 14) {
                    VStack(alignment: .leading, spacing: 2) {
                        MetricLabel(language.text("metric.total_tokens"))
                        MetricNumber(value: session.totalTokens, size: 24)
                    }
                    Spacer()
                    if let c = Pricing.cost(of: session), c.usd > 0 {
                        stat(language.text("conversation.cost"), c.usd.usdAbbreviated)
                    }
                    stat(language.text("conversation.messages"), "\(session.messageCount)")
                    if let d = session.duration {
                        stat(language.text("conversation.duration"), d.compactDuration)
                    }
                }

                CompositionBar(session: session)

                if let m = session.model {
                    Text(m)
                        .font(.system(size: 9, design: .monospaced))
                        .foregroundStyle(Theme.textTertiary)
                        .lineLimit(1)
                }
            }
        }
    }

    private func stat(_ label: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            MetricLabel(label)
            Text(value)
                .font(.system(size: 13, weight: .semibold, design: .default))
                .monospacedDigit()
        }
    }

    // MARK: Transcript

    @ViewBuilder
    private var transcript: some View {
        if loading {
            HStack(spacing: 6) {
                ProgressView().controlSize(.small)
                Text(language.text("conversation.loading"))
                    .font(.system(size: 10))
                    .foregroundStyle(Theme.textTertiary)
            }
            .frame(maxWidth: .infinity, alignment: .center)
            .padding(.vertical, 32)
        } else if messages.isEmpty {
            EmptyState(
                icon: "text.bubble",
                title: language.text("conversation.empty")
            )
        } else {
            MicroHeader(
                language.format(
                    "conversation.count",
                    language.messageCount(messages.count)
                )
            )
                .padding(.top, 4)
            LazyVStack(alignment: .leading, spacing: 6) {
                ForEach(Array(messages.enumerated()), id: \.element.id) { i, m in
                    // A ≥10 min silence gets a centered time marker, so long
                    // sessions keep their rhythm without per-bubble noise.
                    if let ts = m.timestamp, i > 0,
                       let prev = messages[i - 1].timestamp,
                       ts.timeIntervalSince(prev) >= 600 {
                        timeMarker(ts)
                    }
                    MessageBubble(message: m, agent: session.agent)
                }
            }
        }
    }

    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm"
        return f
    }()

    private func timeMarker(_ date: Date) -> some View {
        HStack(spacing: 6) {
            Rectangle().fill(Surface.hairline).frame(height: 0.5)
            Text(Self.timeFormatter.string(from: date))
                .font(.system(size: 8, design: .default))
                .monospacedDigit()
                .foregroundStyle(Theme.textTertiary)
                .fixedSize()
            Rectangle().fill(Surface.hairline).frame(height: 0.5)
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Token composition

/// Single stacked bar of the four token streams in the agent's color at
/// discrete opacities, with a value legend. Shows at a glance why a 200M
/// session cost 200M (usually: cache reads).
struct CompositionBar: View {
    let session: SessionSummary
    @Environment(\.appLanguage) private var language

    private var parts: [(label: String, value: Int, opacity: Double)] {
        [
            (language.text("tokens.output"), session.outputTokens, 1.0),
            (language.text("tokens.input"), session.inputTokens, 0.55),
            (language.text("tokens.cache_write"), session.cacheCreationTokens, 0.32),
            (language.text("tokens.cache_read"), session.cacheReadTokens, 0.16),
        ].filter { $0.1 > 0 }
    }

    var body: some View {
        let total = parts.reduce(0) { $0 + $1.value }
        if total > 0 {
            VStack(alignment: .leading, spacing: 6) {
                GeometryReader { geo in
                    HStack(spacing: 1) {
                        ForEach(parts, id: \.label) { p in
                            RoundedRectangle(cornerRadius: 1.5)
                                .fill(session.agent.color.opacity(p.opacity))
                                .frame(width: max(2, geo.size.width * Double(p.value) / Double(total)))
                        }
                    }
                }
                .frame(height: 5)
                .clipShape(Capsule())

                HStack(spacing: 10) {
                    ForEach(parts, id: \.label) { p in
                        HStack(spacing: 3) {
                            Circle()
                                .fill(session.agent.color.opacity(p.opacity))
                                .frame(width: 5, height: 5)
                            Text("\(p.label) \(p.value.tokenAbbreviated)")
                                .font(.system(size: 8.5, design: .default))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(parts.map { "\($0.label) \($0.value.tokenAbbreviated)" }.joined(separator: ","))
        }
    }
}

// MARK: - Bubbles

struct MessageBubble: View {
    let message: ChatMessage
    let agent: AgentKind

    var body: some View {
        switch message.role {
        case .tool:
            HStack(spacing: 4) {
                Image(systemName: "wrench.adjustable")
                    .font(.system(size: 7, weight: .semibold))
                Text(message.text)
                    .font(.system(size: 9, design: .monospaced))
                    .lineLimit(1)
            }
            .foregroundStyle(Theme.textTertiary)
            .padding(.leading, 10)

        case .user:
            HStack {
                Spacer(minLength: 48)
                Text(message.text)
                    .font(.system(size: 11))
                    .textSelection(.enabled)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        agent.color.opacity(0.18),
                        in: UnevenRoundedRectangle(
                            topLeadingRadius: 12, bottomLeadingRadius: 12,
                            bottomTrailingRadius: 4, topTrailingRadius: 12,
                            style: .continuous
                        )
                    )
            }

        case .assistant:
            HStack {
                Text(message.text)
                    .font(.system(size: 11))
                    .textSelection(.enabled)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .background(
                        Surface.card,
                        in: UnevenRoundedRectangle(
                            topLeadingRadius: 12, bottomLeadingRadius: 4,
                            bottomTrailingRadius: 12, topTrailingRadius: 12,
                            style: .continuous
                        )
                    )
                    .overlay(alignment: .leading) {
                        // Whisper of identity on the speaking edge.
                        UnevenRoundedRectangle(
                            topLeadingRadius: 12, bottomLeadingRadius: 4,
                            bottomTrailingRadius: 12, topTrailingRadius: 12,
                            style: .continuous
                        )
                        .strokeBorder(agent.color.opacity(0.25), lineWidth: 0.5)
                    }
                Spacer(minLength: 48)
            }
        }
    }
}
