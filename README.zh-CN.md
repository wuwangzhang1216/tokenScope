<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/tokenScope-icon-reverse.svg">
    <img src="assets/brand/tokenScope-icon-primary.svg" width="80" alt="tokenScope" />
  </picture>
</p>

<h1 align="center">tokenScope</h1>
<p align="center"><em>See every token.</em></p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-blue.svg" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-lightgrey.svg" alt="macOS 14+">
  <img src="https://img.shields.io/badge/swift-6-orange.svg" alt="Swift 6">
</p>

<p align="center"><a href="README.md">English</a> · <strong>简体中文</strong></p>

macOS 菜单栏应用：统计、监控并预测本地 AI 编码 agent（Claude Code / Codex / opencode / Grok）的 token 用量。毛玻璃风格。

![demo](demo/tokenScope-demo.gif)

▶ 高清版：**[demo/tokenScope-demo.mp4](demo/tokenScope-demo.mp4)** — demo 中所有数据均为虚构；应用本身只读取你本机的会话文件，无任何网络访问。

| 监控 | 统计 | 历史 |
|---|---|---|
| ![monitor](docs/monitor.png) | ![stats](docs/stats.png) | ![history](docs/history.png) |

## 功能

- **全量统计**：扫描 Claude Code（`~/.claude/projects`）、Codex（`~/.codex/sessions` + `~/.codex/archived_sessions`）、opencode（`~/.local/share/opencode/opencode.db`，SQLite）与 Grok（`~/.grok/sessions`）的全部会话，按天/按 agent 汇总 token 用量（输入 / 输出 / 缓存读 / 缓存写）
- **成本统计**：按**消息级**归属模型（Claude 会话中途会切 Opus/Fable/Haiku），乘官方 API 价目表折算成本，统计页有 agent 成本卡和「按模型」明细。价目表见 [Pricing.swift](Sources/TokenScope/Prediction/Pricing.swift) / [OpenAIPricing.swift](Sources/TokenScope/Prediction/OpenAIPricing.swift)（2026-07-16 核，含 xAI Grok）
- **实时监控**：FSEvents + 增量 tail 解析，正在运行的任务实时显示 token 消耗曲线、速率（tokens/min）、上下文窗口占用
- **消耗预测**：基于历史会话的经验分布做条件分位数估计——"历史上消耗到当前量的会话，最终中位数 / P90 是多少"，随任务推进预测收窄
- **会话历史**：可搜索的会话列表，点开查看完整对话内容

> 成本是**按官方 API 价格折算的等价值**，不是真实花费——用户的 Codex 通常走 ChatGPT 订阅（扣 credit）、Claude / Grok 走订阅，UI 已标注「按官方 API 价格折算」。opencode 的 SQLite 库自带 `cost` 列，优先直接用。`gpt-5.3-codex-spark` 无官方 API 价（ChatGPT Pro 预览），用兄弟型号估算；未知模型不折算成本（显示「—」）。

## 构建

```bash
./scripts/make_app.sh     # 产出 build/TokenScope.app
open build/TokenScope.app
```

或开发调试：`swift run TokenScope`。headless 验证：`--benchmark`（全量扫描数据核对）、`--render <dir>`（渲染三个面板为 PNG）、`--opencode-check`（SQLite 源核对）、`--grok-check`（Grok 会话源核对）、`--demo <scene>`（在虚构数据上运行脚本化演示场景，供录制）

## 品牌

标志（开口圆环 + 一枚 token）、色板与 Inter 字体来自 tokenScope 品牌套件（`assets/brand/`）。Inter 按其自带许可打包（`Sources/TokenScope/Resources/INTER-LICENSE.txt`）。

## 参与贡献

欢迎 issue 与 PR——请先读 [CONTRIBUTING.zh-CN.md](CONTRIBUTING.zh-CN.md)（构建、验证工具、以及"本地优先、数字诚实"的底线）。

## License

[MIT](LICENSE)

## 实现要点（血泪坑）

- **Codex fork/resume 计数陷阱**：续传/fork 的 rollout 文件继承父会话的累计 `total_token_usage`，直接取末值会重复计数上亿 token。本文件自身用量 = `last_total − first_total + first_event.last_token_usage`
- **Claude 子 agent 转录是独立文件**（`<会话uuid>/subagents/**/agent-*.jsonl`），其用量不在主文件中，需合并进父会话；同目录 `journal.jsonl` 是另一种 schema，跳过
- **用量去重**：Claude 一次 API 响应按 content block 拆成多行（同 `message.id`），子 agent 文件中早期行是流式部分值——按 id 保留最后一行
- **运行检测**：Claude 用 `~/.claude/sessions/<pid>.json` + `kill -0`；Grok 用 `~/.grok/active_sessions.json` + `kill -0`；Codex 用文件 mtime 窗口
- **Grok 用量来源**：`updates.jsonl` 里 `turn_completed.usage` 是 durable 的按 turn 累计（`inputTokens` 含 cache，需减 `cachedReadTokens` 得 uncached）；进行中的 turn 还没有 `turn_completed` 时，用 `~/.grok/logs/unified.jsonl` 的 `shell.turn.inference_done` 补全；`_meta.totalTokens` / `signals.json` 只是上下文占用
- **性能**：会话数据可达几十 GB，解析前先做字节级子串预过滤，摘要按 `(path, size, mtime)` 磁盘缓存，首扫后增量
