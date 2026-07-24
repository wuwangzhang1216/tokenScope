# 参与贡献 tokenScope

[English](CONTRIBUTING.md) · **简体中文**

感谢你的关注！tokenScope 是一个小而专注的 macOS 应用——贡献的标准就一条：
「保持快、保持本地、对数字诚实」。

## 环境搭建

```bash
git clone https://github.com/wuwangzhang1216/tokenScope.git
cd tokenScope
swift build            # macOS 14+，需 Xcode 命令行工具
swift run TokenScope   # 从源码运行
```

## 提 PR 前请先验证

项目自带验证工具链，请务必跑一遍：

```bash
swift build -c release
.build/release/TokenScope --benchmark        # 数据层数字核对：各 agent 总量必须合理
TS_DEMO_DATA=1 TS_LANGUAGE=en \
  .build/release/TokenScope --render /tmp/ui-en
TS_DEMO_DATA=1 TS_LANGUAGE=zh-Hans \
  .build/release/TokenScope --render /tmp/ui-zh
```

上面的两条渲染命令使用确定性的虚构数据，可以安全地用于公开 UI 审查。
不设置 `TS_DEMO_DATA=1` 时，benchmark 与 render 可能读取真实本机会话，
输出可能包含项目名、会话标题、成本或提示内容。向公开 Issue 或 PR 附加
内容前请逐项检查并脱敏；parser bug 优先提供最小化的合成 schema 样本。

如果改动涉及解析逻辑，请说明你针对哪个 fixture 或真实 schema 场景做了
测试（Codex fork/resume 累计值继承和 Claude 子 agent 独立文件是两个经典坑——
见 README「实现要点」一节）。

## 底线

- **永远只在本地。** 不发网络请求，不做遥测，没有例外。
- **绝不编造数字。** 成本由 `Sources/TokenScope/Prediction/*Pricing.swift`
  里的官方价目表算出，核对日期写在注释里。模型没有官方 API 价就显示「—」，
  不要猜。
- **遵守设计系统。** 颜色走 `Surface`/`BrandColor`，动效走 `Motion`，
  控件高度走 `Metrics`（`Views/Glass.swift`）。
- **保持两种语言完整。** 英文是默认产品语言。新增或修改所有用户可见文本时，
  同步更新 `Resources/en.lproj/Localizable.strings` 与
  `Resources/zh-Hans.lproj/Localizable.strings`，并检查两组虚构数据渲染。
  不要翻译存储的会话数据或 parser 输出。
- PR 保持小而单一目的；描述你**验证了什么**，而不只是改了什么。

## 报告 bug

提 issue 时请附上：macOS 版本、哪个 agent 的会话触发了问题，以及尽量提供
一段**脱敏后的**转录片段（去掉真实项目名/路径——这些文件里有你的 prompt）。
