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
.build/release/TokenScope --render /tmp/ui   # 渲染三个 tab 为 PNG——肉眼检查
```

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
- PR 保持小而单一目的；描述你**验证了什么**，而不只是改了什么。

## 报告 bug

提 issue 时请附上：macOS 版本、哪个 agent 的会话触发了问题，以及尽量提供
一段**脱敏后的**转录片段（去掉真实项目名/路径——这些文件里有你的 prompt）。
