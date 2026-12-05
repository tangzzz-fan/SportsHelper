# SportsHelper 项目长期记忆

> **细节不在这里。** 机制与口径的唯一维护点在仓库里：`docs/HANDOFF.md`（怎么干活、踩过的坑）、`docs/specs/BACKLOG.md`（每个决策的证据、试过又撤回的方案）、`docs/FLOW.md`（主流程）、`docs/adr/0001–0007`（四条硬约束）。本文件只留「一进来就会踩」的东西。

## 验收与门禁

- **验收 = 单测全绿**，没有第二档。UI 测试已整体删除（理由见 HANDOFF §6.6），`Shared/A11yIdentifiers.swift` 保留给 VoiceOver。
- **整个生命周期走 matt-pocock skills**（2026-12-05 起）：需求评审 `grilling` → 落纸 `to-spec`/`to-tickets` → 开发 `implement` 驱动 `tdd` → 复核 `code-review` 两轴。写在 `AGENTS.md` §5，是本项目的门禁不是建议。tracker 与领域文档口径在 `docs/agents/`。
- 改了 `DongKe/Services`（AI 客户端 / 语音 / TTS）自己上模拟器点一遍那个功能——那里没有自动化兜底，写在明处。
- 单文件 **≤500 行（不含空行）**，门禁扫 `DongKe/ DongKeCore/ DongKeCoreTests/ Shared/`。
- 加动作只动三处：`ExerciseCatalog{Lower,Upper,Core}`、`ExerciseAliasResolver.aliases`（≥3 叫法且认得出自己）、`gen_figures.py` 的 MAPPING + `FigureLibraryTests.records`。`PlanCatalog.items` 已派生，不用动。
- **ARCHITECTURE 会撒谎**（§12 仍写「自绘参数化骨架」，实际是 workout-guide 的 SVG path）。改完文档跑一次类型名比对，别靠人读。

## 跑测试：必须 Python 包一层

`xcodebuild test` 跑完**不退出**（Xcode 27 解 5 位 build 号死循环）。三步：`build-for-testing` → Python `Popen` + `wait(90)` + `kill()` → 只认日志里的 `Test run with` / `✘ Test`，**不认退出码**。`OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -disable-sandbox'` 是必需项，否则 `@Observable` 报 malformed response。macOS 没有 GNU `timeout`。

## 环境

- **Xcode 27.2 已在 `/Applications`**（2026-11-02 起本机能编能跑）。模拟器 UDID 会变，用 `xcrun simctl list devices available` 现查（iPhone 18 Pro 当前是 `298A26A4-853E-40FD-A42C-08531FC1DF06`）。
- **读模拟器里的 UserDefaults plist 必须先 `terminate`**：`set` 只写进程缓存，磁盘 plist 由 cfprefsd 异步刷，运行中读到的是上一次快照——会把「已落盘」误判成「没生效」。见 `.scratch/findings/2026-11-25-userdefaults-plist-lag.md`。
- **构建前必须有 `DongKe/Resources/ai-defaults.json`**（gitignore，缺了直接资源错误）。手写一份 `{"baseURL":"https://api.deepseek.com/v1","model":"deepseek-flash","apiKey":""}` 即可编译，Key 留空。
- 推 origin：2026-11-01 起**直接 `git push` 就通**（环境换成透明代理，7890/57455 都已关闭）。失败先试直连，别照抄旧的 `nc -X connect -x 127.0.0.1:7890`——那条现在会报 `Connection closed`。
- BSD grep 不支持 `\|` 交替，会**静默返回空**——用 `grep -E` 或 rg。看到空结果先怀疑模式。
- **改到 `DongKe/Data/Persistence` 必须装模拟器跑一次**：单测只跑 `DongKeCore`，SwiftData 的谓词写错是 NSException 硬崩，`try?` 吞不掉。踩过的三种见 HANDOFF §6.31。

## 已定调，别再讨论

- 不用 AI 也能开始（ADR-0001）；计划只因用户点的「采纳」而变（ADR-0004）；完成率与剂量分账（ADR-0006）；播报一拍一句、封闭词表（ADR-0007）。
- 素材是 bryllim/workout-guide（衍生自 Everkinetic，CC BY-SA 4.0），上架前 share-alike 与署名要处理；`VoiceClips/*.wav` 是 macOS `say` 产物，**不能随包上架**。
- 内置 Key 走 `DongKe/Resources/ai-defaults.json`（已 gitignore），**上架前必须摘掉**。
- **App Group 不是跨设备共享盘**：iPhone ↔ Watch 只能走 WatchConnectivity；App Group 只放每台设备自己的快照 / 待发队列。详见 `docs/specs/IWATCH-APPGROUPS.md` §0。
- **加 App Group 后 SwiftData 必须显式 `ModelConfiguration(groupContainer: .none)`**：默认 `.automatic` 会把整库搬进共享组，老用户升级后数据看起来全丢。详见 HANDOFF §6.33。
- **Watch 伴生 App 已建**（`DongKeWatch`，bundle id 必须是 `app.dongke.ios.` 前缀）；入口、传输、调试钩子与真机前置见 HANDOFF §6.34。
- **能「开始训练」的入口有四个**（今日页开始 / 短版 / 点通知 / 手表意图），全部过 `SessionLaunchResolver`。新加入口别自己 `new WorkoutSession`——那正是「点通知把进度清零」的成因。设计见 `docs/specs/2026-11-25-session-launch.md`。
- **手表不能单方面重开或新建会话**：iPhone 是会话的唯一真相，`WatchLogInbox` 会把不认识的 `sessionId` 的日志写进库、留下孤儿记录。「重新开始」必须请 iPhone 裁决，8 秒等不到就报联系不上。
- **Watch 日志能自己长出会话**（2026-12-05）：`SessionEntity` 只在记组/结束时写，整节都在 Watch 上记就永远没有会话事实，「训练天」不涨。`SessionRecovery` 从缓存的 `WatchContext` 反推，`WatchLogInbox` **每次收包**都重算（Watch 是一条第发一条）——只补一次会把会话钉在第一组。分母数计划组数，不数 `checkpoint.steps`（`addExtraSet` 会塞额外组）。见 HANDOFF §6.35。
- 界面里贴底面板的布局约束（不写死高度、`onCardHeightChange`/`restingInset`、别把超宽视图放进 ZStack、`clipped()` 会裁覆盖层）只在 `.workbuddy/memory/2026-10-25.md` 记过，改那块先读它。
