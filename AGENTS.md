# 动刻 DongKe — 工程约定

iOS 18+ / watchOS 11+，SwiftUI + SwiftData + Swift 6，零第三方依赖。
**本文件只写「这个项目特有、做错了会出事」的东西。** 机制与踩过的坑的唯一维护点在
`docs/HANDOFF.md`；主流程在 `docs/FLOW.md`；每个决策的证据在 `docs/specs/BACKLOG.md`。

## 1. 构建与测试（命令必须照抄）

```bash
xcodegen generate                     # 改了 project.yml 或新增文件后必须跑
xcodebuild -project DongKe.xcodeproj -scheme DongKe \
  -destination "id=$(xcrun simctl list devices available | grep -m1 'iPhone 18 Pro' | grep -oE '[0-9A-F-]{36}')" \
  -derivedDataPath /tmp/dk-solo build-for-testing \
  OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -disable-sandbox'
```

`-disable-sandbox` 是**必需项**，缺了所有 `@Observable` 报 `swift-plugin-server produced malformed response`。

`xcodebuild test` 跑完**不退出**（Xcode 27 解析 5 位 build 号死循环）。必须 Python 包一层：
`build-for-testing` → `Popen` + `wait(timeout=90)` + `kill()` → **只认日志里的
`Test run with` / `✘ Test "..." failed`，不认退出码**。完整写法见 `docs/HANDOFF.md` §6.25。

验收只有一档：**`DongKeCoreTests` 全绿**。没有 UI 测试（HANDOFF §6.6，已删除）。

唯一的例外是 `DongKeAppTests`（宿主为 App 的单测，**不点任何界面**）：只放 `StoreKitTest` 本地沙盒交易与 Keychain 额度账本这类「没有 App 宿主就跑不起来」的验收，随默认测试一起跑，现在 8 条、1 秒内。它不进 UI 自动化，也不许拿它替代 Core 单测。

Watch target 单独验编译：

```bash
xcodebuild -project DongKe.xcodeproj -scheme DongKeWatch \
  -destination 'generic/platform=watchOS' CODE_SIGNING_ALLOWED=NO build
```

## 2. 生成文件（不要手改）

| 文件 | 生成方式 |
|---|---|
| `DongKe.xcodeproj` | `xcodegen generate`，不入库 |
| `DongKe/Resources/GeneratedFigureData.swift` | `Tools/gen_figures.py` |
| `DongKe/Resources/Assets.xcassets/AppIcon*` | `Tools/IconRender` |
| `VoiceClips/*.wav` | `scripts/render-voice-clips.sh`（macOS `say` 产物，不能上架） |

`DongKe/Resources/ai-defaults.json` 已 gitignore，**构建前必须存在**，否则资源错误。手写：

```json
{"baseURL":"https://api.deepseek.com/v1","model":"deepseek-flash","apiKey":""}
```

## 3. 修改边界

- **四条产品硬约束**（ADR-0001/0003/0004/0006）与播报封闭词表（ADR-0007）不许绕。改之前先读 `docs/adr/`。
- 单文件 **≤500 行（不含空行）**，门禁扫 `DongKe/ DongKeCore/ DongKeCoreTests/ Shared/`。
- 加动作只动三处：`ExerciseCatalog{Lower,Upper,Core}`、`ExerciseAliasResolver.aliases`、`Tools/gen_figures.py` 的 MAPPING + `FigureLibraryTests.records`。
- 改 `DongKe/Data/Persistence` 必须装进模拟器跑一次：单测只跑 Core，SwiftData 谓词写错是 NSException 硬崩，`try?` 吞不掉（HANDOFF §6.31）。
- 加 App Group 后 SwiftData 必须显式 `ModelConfiguration(groupContainer: .none)`（HANDOFF §6.33）。
- 改 `DongKe/Services`（AI / 语音 / TTS）要上模拟器手点一遍该功能：那里没有自动化兜底。

## 4. 已知陷阱（先读再动手）

- BSD grep 不认 `\|` 交替，会**静默返回空**。用 `grep -E` 或 rg。
- 读模拟器里的 UserDefaults plist 前先 `simctl terminate`，否则读到的是上一次快照。
- Watch bundle id 必须是 iOS bundle id 的**子前缀**（`app.dongke.ios.watchkitapp`），否则装不上。
- Watch 的本地休息只在上下文 `updatedAt` 变化时被覆盖，否则「+15 秒」会被旧上下文抹掉。
- `transferUserInfo` 返回只代表「已排队」，不代表送达；成败看 `didFinishUserInfoTransfer` 的 error。
- `docs/ARCHITECTURE.md` 是存档，会撒谎（§12 仍写自绘骨架，实际是 SVG path）。改完文档跑一次类型名比对。

全量清单见 `docs/HANDOFF.md` §6.x 与 §7。

## Agent skills

### Issue tracker

本机 markdown tracker：spec 与 ticket 落在 `.scratch/<feature>/`。见 `docs/agents/issue-tracker.md`。

### Triage labels

五类默认角色，标签串与角色同名。见 `docs/agents/triage-labels.md`。

### Domain docs

single-context：根 `GLOSSARY.md` + `docs/adr/`。见 `docs/agents/domain.md`。

## 5. 强制流程：整个生命周期都走 matt-pocock skills

**这不是建议，是门禁。** 任何「需求 → 代码」的工作，必须按下表选一条路径并把 skill 真正调用起来
（`Skill` 工具加载其 `SKILL.md` 后照做），不许凭记忆模拟它的流程。不确定走哪条时先调 `ask-matt`。

| 阶段 | 必须用的 skill | 什么时候用 |
|---|---|---|
| 需求评审 | `grilling`（有仓库时用 `grill-with-docs`） | 动手前把设计树问空；每个问题带推荐答案 |
| 需求落纸 | `to-spec` → `to-tickets` | 多会话的活；产出 spec 与 tracer-bullet tickets，标 blocking edges |
| 开发 | `implement`（每票一次，票间清上下文） | 单票实现；内部必须驱动 `tdd` |
| 测试 | `tdd` | 先红后绿，一 seam 一测；seam 先与用户确认 |
| 复核 | `code-review`（Standards + Spec 两轴） | 分支/票收尾；固定点必填 |
| 对抗验证 | `interrogate` | 高风险改动，或多端同步这类「静默失败」易发区 |
| 排障 | `diagnosing-bugs` | 有现象但没本质时；未定位本质不许改代码 |
| 收尾 | `retro` | 一次构建结束后回看环境，不回看代码 |

落纸的边界：

- **需求评审没走完 `grilling`，不许写代码。** 遗留问题显式列在 spec 的「未决」里，不许静默假设。
- **`tdd` 的 seam 必须先在 spec 或 ticket 里写明**（本项目 seam 通常落在 `DongKeCore` 的公开类型上，
  Watch App 层只做装配），未确认的 seam 不许写测试。
- **每票收尾跑 `code-review`，固定点用该票的起点 commit。** 复核结论写进 ticket 的 `## Review`。
- 本项目的门禁（§1 测试、§3 边界）优先于 skill 的通用建议：skill 说「跑 typecheck」就换成跑单测。

反例（做了等于没做）：只在回复里说「我按 TDD 做了」，而没有先写失败测试；
把 spec 写在聊天里而不落 `.scratch/<feature>/`；ticket 不分票，一次改五个关注点。
