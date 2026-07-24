<p align="right">
  <a href="README.md">English</a> · <strong>简体中文</strong>
</p>

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/brand/tokenScope-icon-reverse.svg">
    <img src="assets/brand/tokenScope-icon-primary.svg" width="88" alt="tokenScope logo">
  </picture>
</p>

<h1 align="center">tokenScope</h1>

<p align="center"><strong>See every token.</strong></p>

<p align="center">
  面向 AI 编码 Agent 的本地可观测性工具。<br>
  在 macOS 菜单栏统一监控 Claude Code、Codex、opencode 与 Grok Build / CLI 的 Token 消耗、趋势和历史。
</p>

<p align="center">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-MIT-315EF5.svg" alt="MIT License"></a>
  <img src="https://img.shields.io/badge/platform-macOS%2014%2B-111827.svg" alt="macOS 14 or later">
  <img src="https://img.shields.io/badge/toolchain-Swift%206-F05138.svg" alt="Swift 6 toolchain">
  <img src="https://img.shields.io/badge/network-none-10B981.svg" alt="No network access">
</p>

<p align="center">
  <a href="https://github.com/wuwangzhang1216/tokenScope/releases/latest"><strong>下载最新版本</strong></a>
  ·
  <a href="demo/tokenScope-promo.mp4">观看 45 秒产品片</a>
  ·
  <a href="#构建与运行">从源码运行</a>
  ·
  <a href="#参与贡献">参与贡献</a>
</p>

<p align="center">
  <a href="demo/tokenScope-promo.mp4">
    <img src="demo/tokenScope-promo-poster.png" width="960" alt="tokenScope product film title card — See every token">
  </a>
  <br>
  <sub>点击封面播放 1080p 产品片。影片中的项目、会话与数字均为虚构数据。</sub>
</p>

## 为什么需要 tokenScope

当多个编码 Agent 同时工作时，Token 使用通常散落在不同工具、不同文件格式和不同会话里。你能看到每个 Agent 的输出，却很难快速回答：

- 现在有哪些任务在运行？哪一个消耗最快？
- 上下文窗口是否接近上限？
- 这个任务按历史经验最终可能消耗多少 Token？
- 最近 7 天或 30 天，Token 主要花在哪个 Agent、模型和项目上？
- 上周做过的那次工作，属于哪个会话？

tokenScope 把这些问题放进一个原生菜单栏面板。

> tokenScope 不是代理、网关或新的计费层。它不接管模型流量，也不需要 API Key；它只在流量之外读取各 Agent 已经保存在本机的会话记录。

因此，它不会改变 Agent 的执行路径，也不需要把提示词、项目名或使用数据上传到另一项服务。

## 产品演示

![tokenScope demo showing live token monitoring, usage prediction, agent statistics, and searchable session history](demo/tokenScope-demo.gif)

▶ [观看带声音的专业产品片](demo/tokenScope-promo.mp4) · [打开轻量高清 Demo](demo/tokenScope-demo.mp4)

所有公开 Demo 都由 [`DemoFixture.swift`](Sources/TokenScope/DemoFixture.swift) 生成。Demo 模式不会启动真实数据存储，也不会打开本机的会话文件。

## 三个视图，一条完整链路

| 实时监控 | 使用统计 | 会话历史 |
|---|---|---|
| ![Live token monitor for Claude Code, Codex, opencode, and Grok Build or CLI sessions with token rate, context usage, and prediction ranges](docs/monitor.png) | ![Thirty-day token statistics by agent and model with API-equivalent cost and activity heatmap](docs/stats.png) | ![Searchable local AI coding session history filtered by agent and project](docs/history.png) |
| 看见正在运行的任务、近期速率、Token 曲线、上下文占用和历史分位点。 | 按今天、7 天或 30 天比较 Agent、模型、输出量、趋势和 API 价格折算等价值。 | 按 Agent 筛选，按项目或会话标题搜索，并按需查看经过清理且有安全上限的会话记录。 |

菜单栏本身就是第一层信息：平时显示今日 Token 总量；有任务运行时，再追加所有活跃任务的合计消耗速率。

## 核心能力

| 能力 | tokenScope 如何处理 |
|---|---|
| **统一观测** | 将四种 Agent 的 JSONL、SQLite 和目录式会话格式统一为同一套 Session、Token 与模型数据。没有安装的数据源会被自动忽略。 |
| **近实时监控** | 使用 FSEvents、文件增量读取和来源级刷新，展示累计 Token、近期 tokens/min、趋势和可用的上下文占用。刷新速度取决于数据源。 |
| **历史预测** | 用本机近期未被判定为活跃的会话估计当前任务的最终 P50 / P90；适用时按当前速率给出 ETA。 |
| **多 Agent 编队** | 将 Codex 的父任务与子 Agent 自动折叠成一个 Squad，仍可看到每个成员的角色、Token、速率与趋势。 |
| **Token 结构** | 区分未缓存输入、输出、缓存读取和缓存写入；模型在会话中途变化时，尽可能按消息或增量归属到对应模型。 |
| **统计与趋势** | 提供今天、7 天、30 天窗口，按 Agent 与模型汇总，并展示时间趋势和 30 天活跃热力图。 |
| **会话回看** | 扫描本地历史，按 Agent、项目名或会话标题定位工作；有安全上限的会话详情仅在打开时按需构建。 |
| **大数据量优化** | 首次扫描后按 `(path, size, mtime)` 缓存摘要，活动 JSONL 按 byte offset 增量解析，避免每次重新扫描全部内容。 |
| **界面语言** | 首次启动默认英文；可在面板底部齿轮的 Settings 中即时切换 English / 简体中文，选择会保存在本机。 |
| **明暗外观** | 默认跟随 macOS；也可在 Settings 中固定为 System、Light 或 Dark。两套主题使用独立的语义表面与对比层级。 |

“近实时”不等于所有来源都有确定的进程状态：Claude Code 与 Grok Build / CLI 可以结合本机进程信息；Codex、opencode 等来源在部分场景下会根据最近更新时间判断活跃状态。当前实现中，文件事件通常在约 1–2 秒内进入主状态，opencode 与 Grok Build / CLI 的来源级刷新约为 10 秒；使用更新时间判断时，最近约 120 秒内有变化的会话可能被视为活跃。上下文占用同样只在来源提供足够信息时显示。

## 预测是怎样工作的

预测完全在本机完成，也不是一个远程黑箱模型。对一个已经消耗 `c` 个 Token 的任务，tokenScope 会：

1. 从最近 120 天未被判定为活跃的会话中，排除小于 2,000 Token 的短会话。
2. 同项目历史达到 15 个样本时优先使用项目级分布，否则回退到同一 Agent 的历史。
3. 只保留最终 Token 不低于当前消耗 `c` 的会话。
4. 条件样本至少有 5 个时，从最终总量计算 P25、P50 与 P90；界面重点展示中位数和偏保守分位点。
5. 随着任务推进重新计算，因此这些历史分位点会逐渐贴近任务已经到达的位置。

直观地说，tokenScope 回答的是：

> “历史上已经走到当前消耗水平的同类任务，最后通常停在哪里？”

这是一种经验分布估计，不是配额、承诺或经过概率校准的账单预测。“历史会话”在当前实现中指没有被判定为活跃的会话；由于部分来源以最近 120 秒是否更新来判断活跃，闲置、放弃或稍后恢复的会话也可能进入参考池。

条件样本少于 5 个时，显示值不再是经验分位数：当前实现取 `base = max(当前值, 历史最大值)`，再令 `P50 = 1.1 × base`、`P90 = 1.4 × P50`。界面只有在条件样本为 0 时显示“超出历史范围”；1–4 个样本仍沿用 P50 / P90 标签，这是当前已知的表达限制。ETA 只会在近期速率有效、当前值低于 P50，且估算落在 1 分钟到 10 小时之间时显示。

## Token 与成本口径

tokenScope 的统计总量由来源能够提供的 Token 桶组成：

```text
总 Token = 未缓存输入 + 输出 + 缓存读取 + 缓存写入
```

成本数字必须理解为**按 API 价目表折算的等价值**，不是实际账单：

- ChatGPT、Claude 或 Grok 订阅可能按套餐、Credit 或其他规则结算。
- opencode 数据库记录了成本时，tokenScope 优先使用来源自己的数字。
- 其他来源按模型级 Token 桶乘以项目内置价目表；价目表不会联网自动更新。
- 未知模型默认不参与折算。`gpt-5.3-codex-spark` 是已明确记录的例外：由于没有独立 API 价格，当前使用同系列模型价格估算。
- OpenAI 超长上下文附加费无法从现有会话汇总完整还原，因此相关折算可能是下界。
- 一个会话同时包含已知和未知模型时，显示的折算值可能只覆盖可定价部分。

当前 UI 会把这些数字统一标为“API 折算”，但不会进一步区分“来源直接记录”“仅覆盖已知模型”“超长上下文下界”或显示价目表验证日期；需要这些审计信息时，请查看对应价格源码。

实现与价目表见 [`Pricing.swift`](Sources/TokenScope/Prediction/Pricing.swift) 和 [`OpenAIPricing.swift`](Sources/TokenScope/Prediction/OpenAIPricing.swift)。价格更新需要在代码中记录来源、验证日期与适用限制。

## 支持的数据源

| Agent | 本地来源 | 关键处理 |
|---|---|---|
| **Claude Code** | `~/.claude/projects`、`~/.claude/sessions` | 去重流式 usage；识别运行进程；将独立子 Agent 转录折入父会话。 |
| **Codex** | `~/.codex/sessions`、`~/.codex/archived_sessions`、`~/.codex/session_index.jsonl` | 修正 fork / resume 继承累计值造成的重复计数；识别 parent / subagent 并组成 Squad。 |
| **opencode** | `~/.local/share/opencode/opencode.db` | 使用 SQLite read-only 模式查询；利用数据库与 WAL 变化刷新摘要；优先采用来源记录的成本。 |
| **Grok Build / CLI** | `~/.grok/sessions`、`active_sessions.json`、`logs/unified.jsonl` | 结合 durable turn usage、活动进程和 live log，在来源允许时补齐进行中任务。 |

当前数据目录是固定的，还没有自定义数据源路径 UI。tokenScope 只支持上表列出的四类 Agent。

## 工作原理

```mermaid
flowchart LR
    A["本地 Agent 会话源<br/>JSONL · SQLite · session logs"] --> B["Source adapters<br/>只读解析与增量读取"]
    B --> C["统一 SessionSummary<br/>Token · 模型 · 时间 · 项目"]
    C --> D["UsageStore<br/>缓存 · 刷新 · 活跃任务合并"]
    D --> E["本地计算<br/>预测 · 定价 · 趋势聚合"]
    E --> F["macOS 菜单栏<br/>监控 · 统计 · 历史"]
```

核心数据路径没有第三方 Swift Package，也没有运行时网络请求。首次扫描会读取现有会话并生成摘要；之后只处理新增或发生变化的内容。

为了加快启动，tokenScope 会在本机写入一个可失效的摘要缓存：

```text
~/Library/Application Support/TokenScope/summary-cache-v4.json
```

原始 Agent 会话源保持只读。摘要缓存可能包含本地路径、项目名、会话标题、模型和统计数字，因此它也应被视为本机私有数据。

如需清空缓存，请先退出 tokenScope，再删除上述 `summary-cache-v4.json`；下次启动会从原始会话重新生成。卸载应用时，可一并删除 `~/Library/Application Support/TokenScope/`。

## 本地优先与隐私边界

- **没有网络请求**：不上传会话、Token、价格、项目名或提示词。
- **没有遥测**：没有埋点、用户账户或云端控制台。
- **不需要 API Key**：tokenScope 不调用模型 API，也不代理 Agent 流量。
- **原始来源只读**：JSONL 与目录式会话只解析不修改；opencode 数据库以 `SQLITE_OPEN_READONLY` 打开。
- **会话视图按需构建**：首次扫描仍会读取原始会话字节，以提取 Token、时间、模型、项目和会话标题；摘要缓存不会保存完整 transcript。用户打开详情时，应用才会再次读取并构建有消息数、行大小和文本长度上限的会话视图。
- **公开 Demo 与真实数据隔离**：`--demo` 使用完全虚构的 fixture，不会启动 `UsageStore`。

这也意味着：真实 UI、benchmark 和部分开发渲染可能显示项目名、会话标题、成本或提示内容。提交 Issue、PR、截图或日志前，请务必检查并脱敏；不要上传完整 transcript 或数据库。

## 构建与运行

### 下载 Release

从 [GitHub Releases](https://github.com/wuwangzhang1216/tokenScope/releases/latest) 下载 v1.1.0 Universal macOS DMG，打开后将 `TokenScope.app` 拖入“应用程序”。同一 Release 也提供便携 Universal zip 与 SHA-256 校验文件。

v1.1.0 Release 已完成 Developer ID 签名与 Apple notarization，notarization ticket 已 stapled 至 DMG。当前没有自动更新渠道。

### 环境要求

- macOS 14 或更高版本
- Swift 6 toolchain（Xcode 16+ 或对应 Command Line Tools）
- 源码以 Swift 5 language mode 编译
- SwiftPM 没有第三方 Package 依赖
- `rsvg-convert`，`make_app.sh` 用它生成 `AppIcon.icns`

### 构建菜单栏应用

```bash
git clone https://github.com/wuwangzhang1216/tokenScope.git
cd tokenScope

./scripts/make_app.sh
open build/TokenScope.app
```

脚本会生成 Universal `build/TokenScope.app`，复制 Inter 字体资源、生成应用图标，并默认执行本地 ad-hoc codesign。设置 `TOKENSCOPE_SIGN_IDENTITY` 可使用 Developer ID 签名；发行用 DMG、zip 与校验文件由 [`scripts/release.sh`](scripts/release.sh) 生成。

### 开发模式

```bash
swift build
swift run TokenScope
```

tokenScope 是 `MenuBarExtra` 应用；运行后请在 macOS 菜单栏查找它，而不是等待普通 Dock 窗口。

首次启动需要扫描现有会话。数据量较大时第一次会更久，完成摘要缓存后，后续启动和刷新会明显更轻。

应用首次启动默认使用英文，并跟随 macOS 的明暗外观。打开面板底部的齿轮设置，即可即时切换 English / 简体中文，并选择 System、Light 或 Dark；改动不会中断当前扫描或重置界面状态。

## 开发与验证

仓库目前没有独立的自动化测试 target 或 CI gate；准确性通过 release build、真实来源核对工具和 UI 渲染工具共同验证。

```bash
swift build -c release

# 数据层总量与来源核对
.build/release/TokenScope --benchmark

# 渲染三个面板，进行视觉检查
.build/release/TokenScope --render /tmp/tokenscope-ui

# 针对来源的调试检查
.build/release/TokenScope --opencode-check
.build/release/TokenScope --grok-check
```

> **隐私提醒：** 以上检查会读取真实本机会话；输出或截图可能包含项目名、会话标题、成本，来源检查还可能打印会话片段。不要直接把它们贴到公开 Issue 或 PR。

安全的公开演示请使用虚构数据模式：

```bash
.build/release/TokenScope --demo tour

# 用冻结虚构数据生成可公开的英文 / 简中静态截图
TS_LANGUAGE=en TS_DEMO_DATA=1 .build/release/TokenScope --render /tmp/tokenscope-ui-en
TS_LANGUAGE=zh-Hans TS_DEMO_DATA=1 .build/release/TokenScope --render /tmp/tokenscope-ui-zh

# 公开截图可强制使用浅色或深色虚构 Demo
TS_APPEARANCE=light .build/release/TokenScope --demo monitor
TS_APPEARANCE=dark  .build/release/TokenScope --demo stats
```

演示场景还包括 `intro`、`monitor`、`density`、`squad`、`stats`、`history`、`macro` 与 `menubar`。

## 宣传片与媒体素材

本仓库中的专业产品片同样是可复现的：

- 真实 SwiftUI 视图由虚构数据驱动，渲染成可公开使用的明暗主题源画面。
- [`promo/`](promo) 使用 JS / JSX 与 Remotion 为这些同源画面添加字幕、转场和 Motion Graphic。
- 配乐由本地代码合成，不包含第三方音乐或采样。
- 最终成片为 1920×1080、60fps、H.264 + AAC。

完整预览、渲染与衍生媒体流程见 [`promo/README.md`](promo/README.md)。

## 项目结构

| 路径 | 职责 |
|---|---|
| [`Sources/TokenScope/main.swift`](Sources/TokenScope/main.swift) | 应用入口与 headless 验证模式分发 |
| [`App/`](Sources/TokenScope/App) | 菜单栏生命周期、UI 状态、统计与模型聚合 |
| [`Store/`](Sources/TokenScope/Store) | 全量扫描、增量更新、FSEvents、缓存和来源合并 |
| [`Parsing/`](Sources/TokenScope/Parsing) | Claude / Codex JSONL、opencode SQLite、Grok Build / CLI session / log 解析 |
| [`Prediction/`](Sources/TokenScope/Prediction) | 条件分位数预测与 API 价格折算 |
| [`Views/`](Sources/TokenScope/Views) | 监控、统计、历史和设计系统 |
| [`DemoFixture.swift`](Sources/TokenScope/DemoFixture.swift) / [`DemoMode.swift`](Sources/TokenScope/DemoMode.swift) | 与真实数据隔离的虚构 Demo |
| [`promo/`](promo) | 产品片时间线、素材 staging 与原创音轨 |

## 当前边界

- 仅支持 macOS 14+。
- GitHub Releases 提供已完成 Developer ID 签名与 Apple notarization 的 Universal macOS DMG 和 zip，notarization ticket 已 stapled 至 DMG；当前没有自动更新渠道。
- 只读取固定默认目录中的 Claude Code、Codex、opencode 与 Grok Build / CLI 数据。
- 当前没有 Agent 版本 / schema 兼容矩阵；上游本地格式变化后，parser 可能需要同步适配。
- Token 与上下文字段受各来源 schema 限制，不保证四种来源完全对称。
- 预测依赖本机历史样本，不能替代预算、限额或账单系统。
- 成本是静态价目表折算的 API 等价值，不是实际订阅支出。
- 历史搜索匹配项目名和会话标题，不搜索所有消息正文。
- 历史列表扫描完整数据，但界面一次最多展示最近 300 个筛选结果。
- 会话阅读器最多加载 1,500 条经过清理的消息，并跳过超大内容。

这些限制会在代码中明确保留，而不是用一个看起来更强、但无法被数据证明的数字掩盖。

## 参与贡献

欢迎 Issue、Pull Request、文档改进和新的本地数据源适配。即使你第一次参与 Swift 或开源项目，也可以从一个小而清晰的问题开始。

特别欢迎这些方向：

- 新 Agent 或新会话 schema 的本地 source adapter
- parser 正确性、fork / resume、subagent 合并与大数据量性能
- fixture 驱动的 parser 回归测试与 macOS CI
- 有明确来源、验证日期和限制说明的价格更新
- 预测方法与可解释性
- 深色 / 浅色界面、Reduce Motion、可访问性和本地化
- 虚构 Demo fixture、宣传片镜头、文档和翻译

开始之前请阅读 [`CONTRIBUTING.zh-CN.md`](CONTRIBUTING.zh-CN.md)。项目的三条底线是：

1. **Local-only**：不增加网络请求、遥测或上传。
2. **数字诚实**：区分事实、折算和估计；无法可靠计算时显示未知。
3. **尊重私密数据**：不提交真实 transcript、数据库、项目路径或未经审查的截图与日志。

一个高质量 PR 应该：

- 保持改动小、单一目的，并说明为什么需要它。
- 写明实际运行过的构建与验证命令。
- parser 改动说明覆盖的 schema、验证方法，以及可行时使用的最小合成样例。
- UI 改动附经过脱敏的深色与浅色截图。
- 价格或估算更新注明来源、验证日期与已知局限。

你可以从以下入口开始：

- [提交 Bug 或功能建议](https://github.com/wuwangzhang1216/tokenScope/issues/new/choose)
- [浏览现有 Issues](https://github.com/wuwangzhang1216/tokenScope/issues)
- [查看 Pull Requests](https://github.com/wuwangzhang1216/tokenScope/pulls)
- [私下报告安全问题](SECURITY.md)

提交 Bug 时，请包含 macOS 与 Swift / Xcode 版本、受影响的 Agent 及版本、最小复现步骤、预期与实际结果。优先提供合成样例；如果必须摘录真实 schema，请先移除提示词、项目名、用户名和绝对路径。较大的功能或架构改动，建议先开 Issue 对齐边界。

当前还没有通用 fixture runner：`--demo` 用于安全展示 UI，不验证真实 parser schema。parser 贡献者需要在 PR 中说明自己怎样验证了输入格式；建立可共享、无隐私数据的 fixture 测试体系本身就是非常欢迎的贡献。

<details>
<summary><strong>实现细节：怎样守住计数准确性</strong></summary>

### Codex fork / resume

续传或 fork 的 rollout 可能继承父会话的累计 `total_token_usage`。直接取最后一个累计值会重复计数。tokenScope 用当前文件的累计值差分，再补上首事件自身用量，得到该 rollout 的实际增量。

### Claude Code 子 Agent

Claude 子 Agent 转录位于独立的 `subagents/**/agent-*.jsonl` 文件，它们的用量不一定出现在主文件中。tokenScope 单独解析后再折入父会话，同时跳过不同 schema 的 `journal.jsonl`。

### 流式 usage 去重

Claude 一次响应可能按 content block 写入多行；子 Agent 文件中的早期行还可能只是流式中间值。tokenScope 按请求与消息标识保留最终 usage，避免重复累加。

### Grok Build / CLI 进行中用量

已完成 turn 的 `turn_completed.usage` 是 durable 来源；当前 turn 尚未完成时，tokenScope 在可用情况下用 `unified.jsonl` 的推理完成事件补齐，下一次 durable 数据到达后再以它为准。

### 大型会话库

本地会话可能达到数十 GB。解析器会先做低成本字节过滤，摘要按文件大小与修改时间缓存，活动文件只 tail 新增内容。

</details>

## 品牌与许可

tokenScope 代码采用 [MIT License](LICENSE)。

标志、色板与设计 Token 位于 [`assets/brand/`](assets/brand)。Inter 字体按其自带许可打包，见 [`INTER-LICENSE.txt`](Sources/TokenScope/Resources/INTER-LICENSE.txt)。

如果 tokenScope 帮你更清楚地理解了本地 Agent 的工作方式，欢迎 Star、分享使用反馈，或者带着一个小改进来贡献。
