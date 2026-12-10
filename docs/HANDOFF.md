# 换机接手说明

本文是给人看的交接单，不是规范。规范只有两份：`docs/FROZEN-BASELINE.md` 与 `docs/SPEC.md`。**主流程看 `docs/FLOW.md`**（唯一维护点，改入口或保存时机同步改它）。

## 1. 当前状态

| 项 | 状态 |
|---|---|
| 方案门 | 已放行（用户「方案通过」） |
| 文档 | 已冻结。PRD / ARCHITECTURE / UIUX 只作存档依据，冲突时以 FROZEN + SPEC 为准 |
| 工程 | `project.yml`（XcodeGen）已可生成 `DongKe.xcodeproj`；DongKeCore framework（iOS + watchOS 多 destination）+ DongKe app + DongKeWatch（watchOS 11，嵌入 iOS app 的 `Watch/`）+ DongKeCoreTests。UI 测试目标已删除（§6.21），`Shared/A11yIdentifiers.swift` 仍编进 App，供 VoiceOver 与将来任何自动化使用 |
| 代码 | Domain 已实现（JSON 抽取 / 解码 / 校验 / 归一 / 自由文本解析 / 执行流 / 休息状态机 / 周排程 / 完成率 / 计划生成 / 导入编排 / 动作库 / 图示 / AI 契约 / 断点策略 / 通知负载）+ 图示模块（开源素材 / 可换源 / 点按播放）+ 玻璃材质层 + AI 直连（Keychain / 提示词 / 三级降级 / 错误映射）+ 训练执行收尾（组级明细 / 跳过三态 / 30 分钟断点续练 / 前台通知与深链 / 触觉声音）+ 设置页收尾（AI 配置 / 关于 / 清空全部数据）+ 今日页提醒健康条 + 字号令牌 `Typography`（Dynamic Type 到 AX5）+ 训练页要点与「做不动」三选 + 记录页周图改用 Swift Charts。SPEC §7 的 13 页清单**全部落地**：引导 5 屏、今日、训练执行、休息、完成总结、计划、计划导入（粘贴 → 校对 → 保存 / AI 生成 + 一句话语音 / 文字）、理解确认、动作库、动作详情、记录、设置（提醒 + AI + 关于 + 清空）+ 训练播报（ticket 07–09）与语音输入（ticket 06）。工程侧补上了 `Assets.xcassets`（AppIcon，`Tools/IconRender` 可重渲）与 `PrivacyInfo.xcprivacy`（见 §6.24）；**Watch 伴生 App 代码完成**（target / 上下文同步 / 训练页 / 倒计时 / 日志回传 / 版本阻断），端到端待真机（§6.34） |
| 数据 | 训练记录、组级明细（三态 + 跳过原因）、档案、计划走 SwiftData，**库固定在 App 容器**（`ModelConfiguration(groupContainer: .none)`，见 §6.33）；断点存在 UserDefaults `dk.workout.checkpoint`（当天有效），同时镜像到 App Group `workouts/checkpoint-{id}.json` 供 Watch 续练；WatchContext 经 WCSession 下发并缓存为 `workouts/watch-context.json`；Watch 回传的组日志先落 `workouts/pending-logs.jsonl`，再经 `WatchLogInbox` 进 SwiftData；提醒按计划排程（≤7 条、先清后排）+ 休息计时临时通知；计划由引导档案生成，也可粘贴文本 / JSON 导入，或走用户自填的 AI 端点生成 |
| 测试 | **单测全绿**（`-only-testing:DongKeCoreTests`，条数看日志，不在此处维护——写死的数字必然过期）；AI 契约 44 条、AI 传输层 15 条、断点续练 9 条、通知负载 6 条、提醒健康度 9 条、导入标题 3 条、距离型目标 6 条、完成口径 13 条、解析边界 86 条、名词覆盖 16 条、一句话意图 36 条、播报文案 25 条、播报闸门 11 条、播报流程 16 条、语音输入 42 条、主肌群覆盖 8 条、组余力 6 条。**无 UI 测试**（§6.21） |
| Gate 2 | 已放行并全部转绿 |
| 远端 | `git@github.com:tangzzz-fan/SportsHelper.git`，main |

## 2. 新机器要装什么

| 依赖 | 要求 | 为什么 |
|---|---|---|
| Xcode | 27.1（iOS 27 SDK） | 目标 iOS 18.0，Swift 6 language mode + 完整并发检查 |
| XcodeGen | 任意近期版本，`brew install xcodegen` | 工程文件由 `project.yml` 生成，`.xcodeproj` 不入库 |
| iOS 18 模拟器 | 任一 iPhone 机型 | 跑测试与截图 |
| Git | 能推 https 或 ssh | 续提交。https 偶发 `HTTP2 framing layer`，遇错加 `--http1.1` |

零第三方依赖，不需要 CocoaPods / SPM 拉包。

## 3. 装完先验三件事

```bash
git clone https://github.com/tangzzz-fan/SportsHelper.git && cd SportsHelper
xcodegen generate
xcodebuild -project DongKe.xcodeproj -scheme DongKe \
  -destination 'platform=iOS Simulator,name=iPhone 16' \
  OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -disable-sandbox' test
```

预期：生成工程成功；单测全绿。若出现大量失败，先看 `~/.workbuddy/skills/ios-build-test/scripts/ios-run.sh probe` 的模拟器探测结果，别先怀疑代码。

**只有一个测试目标**（`DongKeCoreTests`）。UI 测试已取消（§6.21）。

`OTHER_SWIFT_FLAGS` 里的 `-disable-sandbox` 不是可选项：Xcode 27.1 的编译期沙盒会让 `swift-plugin-server` 输出畸形响应，`@Observable` 全部报「macro implementation not found」。见 §6.25。

`ios-run.sh` 的尾巴会打 `Executed 0 test` + `TEST SUCCEEDED`——XCTest 计数器不认 Swift Testing，真实结果看日志里的 `Test run with N tests passed`。

## 4. 专家团怎么续上

专家团本身跟着账号走，不跟着机器走；但**团队成员的对话上下文不迁移**——换机后是全新的三个角色，它们只知道你这次告诉它们的东西。

1. 新机器装 WorkBuddy，登录同一账号。
2. 左侧「专家」→ 选 `MvpDevExpertTeam`（与旧机同一个专家包）。
3. 首条消息把下面这段整套粘进去，不要只说「继续」：

> 接手动刻（DongKe）项目，仓库已 clone 在本机。先按顺序读：`docs/HANDOFF.md`（本文件）、`docs/FROZEN-BASELINE.md`、`docs/SPEC.md`、`docs/GATE-2-TEST-REPORT.md`、`.workbuddy/memory/2026-10-22.md`。
> 铁律：开发唯一依据是 FROZEN + SPEC，PRD / ARCHITECTURE / UIUX 只作存档，不许再跨角色对账或改写文档。
> 现状：文档已冻结，Gate 2 已放行；197 条测试全绿，构建通过。
> 现在只做一件事：复述你读到的 MVP 范围、三条硬口径（字体零打包 / 占位键 `_generic` / 帧数动态 3 静力 2），然后停下等我放行。不要写代码，不要改文档。

第 4 步是刻意设计的验收：让新团队先复述，确认它读的是文件当前版本而不是旧记忆。旧机上反复出现的返工，全部来自角色凭记忆对账。

## 5. 已定的三条硬口径

不要在新环境重新讨论这三条，改口径等于返工：

| 口径 | 结论 | 位置 |
|---|---|---|
| UI 风格 | **Apple 原生**：NavigationStack / insetGrouped List / TabView / 系统语义色 / SF 字阶；深青绿 `#0E7C66` 只作 tint、选中态、进度环、主按钮 | 2026-10-22 用户裁决，取代 UIUX 的自建视觉体系 |
| UI 出稿工具 | OpenDesign（本机 daemon `127.0.0.1:7456`，项目 `dongke-native`，skill `swiftui-design`）；设计稿只作实施依据，不参与文档对账 | 同上 |
| 字体 | 零打包。`UIAppFonts` 为空，仓库无字体文件；倒计时用系统等宽 + `.monospacedDigit()`；字号与字族只在 `Theme/Typography.swift` 出现；88pt 是全项目唯一自定字号 | SPEC §4 / §8、ARCH §14.4 |
| 占位骨架键名 | `_generic`（不是 catalogId，下划线前缀保住「白名单严格等于 18 个」） | ARCH §12.5 第 1 条 |
| 骨架帧数 | 动态动作恰 3 帧（起始 / 最吃力点 / 回起始），`staticHold: true` 的静力动作恰 2 帧，`_generic` 恰 1 帧 | ARCH §12.5 第 2 条 |

其余冻结项见 `docs/FROZEN-BASELINE.md` 的 12 条决策。

## 6. 目录约定

| 路径 | 说明 |
|---|---|
| `docs/` | 规范与样本。`FROZEN-BASELINE.md`、`SPEC.md` 是上位依据 |
| `docs/specs/` | 本轮 spec。`2026-10-22-figure-and-glass.md` 是素材替换 + 玻璃界面的现行依据 |
| `docs/design/` | 设计稿快照（`<日期>-<页面名>/index.html` + `brief.md` + `shots/`），只作实施依据，不参与文档对账 |
| `.scratch/<feature>/issues/` | 本地 ticket 看板，一票一文件；`README.md` 是索引与当前前沿 |
| `DongKeCore/` | Domain：模型、解析、排程、休息状态机、图示。只 import Foundation |
| `DongKe/DesignSystem/` | 主题令牌与玻璃修饰器（`glassSurface`）；`Icons.swift` 是 SF Symbols 的唯一入口，页面里不得出现 `Image(systemName: "字面量")` |
| `DongKe/` | App 层：Features / Services / Data / App |
| `DongKeCoreTests/` | Swift Testing，纯逻辑，不依赖模拟器 UI |
| `.workbuddy/memory/` | 工作日志，**已纳入 git**，换机随仓库带走 |

## 6.0 导入链路（别人给的计划怎么变成结构化计划）

三种输入形状走同一条链路，代码都在 `DongKeCore/Import/`：

```
任意 JSON / 表格 / 列表 / 散文
        ↓  适配器链（PlanDraftParser：表格 → 行扫描；JSON 走 DraftJSONAdapter）
   PlanDraft（容错中间层：动作名原样留、剂量可缺、每行记出处）
        ↓  实体解析（ExerciseAliasResolver）+ 补默认值
   WorkoutPlan（7 天骨架 + PlanValidator）
        ↓
   校对页（假设逐条列出、未识别动作可标可换）
```

要加一种新格式，只加一个适配器产出 `PlanDraft`，编译器与页面都不用动。要给某个 agent 定契约，就让它输出 `AIPromptBuilder.copyablePrompt(profile:)` 里那份提示词要求的 JSON——直连 AI 与「复制提示词」按钮**共用同一份** system prompt（ARCH §8.3），不再维护第二套模板。

**剂量单位的三种形态都在 `SetTarget` 上**：`reps`（次）、`durationSec`（秒）、`distanceM`（米）。行扫描已经把 `5 公里 / 1.5 公里 / 800 米 / 3km` 解析成 `distanceM`（公里 ×1000 存米）；显示统一走 `SetTarget.doseText`（≥1000 米自动变「5 公里 / 1.5 公里」，否则「800 米」），耗时估算统一走 `estimatedWorkSeconds`（次数 ×3 秒、时长原值、距离每米 0.4 秒）。**新增目标类型时这两处必须一起改**，否则训练页会把它当「次」显示、时长估算按 3 秒算。

### 库外动作的三层处理（22–24）

计划里出现库里没有的动作时，**不拦、不扔、不静默改写**，分三层：

| 层 | 触发 | 结果 | 用户看到 |
|---|---|---|---|
| 猜 | 别名命中但原文带库内覆盖不到的限定词（杠铃 / 箱式 / 保加利亚 / 单腿 …） | 仍按最接近的动作计入 | 橙色「按深蹲计入」，标题保留原文名 |
| 记 | 用户在校对页改过一次 | 写进 `dk.alias.memo`（UserDefaults） | 青色「上次记为深蹲」，下次导入不再问 |
| 存 | 用户点「存为我的动作」 | SwiftData `UserExerciseEntity`，id 与计划里的 `custom_<slug>` 同一个 | 动作库多一个「我的动作」分区，青色「我的动作」徽标 |

关键不变量：`CustomExerciseId.id(for: name)` 是唯一的 slug 生成处，`custom_` 前缀在计划、我的动作、图示兜底三处指的是同一个 id。修它之前先看 `UnknownExerciseTests`。

`ExerciseAliasResolver.aliases` 是**唯一**别名表（行扫描的多动作切分也读它）；不要再另建一份，重复过两次都出过事。

## 6.1 截图自检钩子

调试构建支持用环境变量直达某一屏（仅 `#if DEBUG`，发布构建无此分支）：

```bash
xcrun simctl terminate booted app.dongke.ios
SIMCTL_CHILD_DK_PREVIEW=workout xcrun simctl launch booted app.dongke.ios   # 训练执行
SIMCTL_CHILD_DK_PREVIEW=plan    xcrun simctl launch booted app.dongke.ios   # 计划
SIMCTL_CHILD_DK_PREVIEW=history xcrun simctl launch booted app.dongke.ios   # 记录
SIMCTL_CHILD_DK_PREVIEW=rest    xcrun simctl launch booted app.dongke.ios   # 休息面板
SIMCTL_CHILD_DK_FORCE_LEGACY_GLASS=1 xcrun simctl launch booted app.dongke.ios  # 强制走 iOS 18 玻璃回退分支
SIMCTL_CHILD_DK_SEED_SESSION=1 xcrun simctl launch booted app.dongke.ios       # 写一条训练记录（验持久化）
SIMCTL_CHILD_DK_REQUEST_PROVISIONAL=1 xcrun simctl launch booted app.dongke.ios # 静默授权，验提醒排程
SIMCTL_CHILD_DK_PREVIEW=onboarding SIMCTL_CHILD_DK_ONBOARD_STEP=0..4 xcrun simctl launch booted app.dongke.ios  # 引导各屏
SIMCTL_CHILD_DK_COMPLETE_ONBOARDING=1 xcrun simctl launch booted app.dongke.ios # 用默认值完成引导
SIMCTL_CHILD_DK_RESET_PROFILE=1 xcrun simctl launch booted app.dongke.ios       # 清掉档案，回到未引导
SIMCTL_CHILD_DK_PREVIEW=summary xcrun simctl launch booted app.dongke.ios      # 完成总结（预置 4 组完成 + 1 组降阶）
SIMCTL_CHILD_DK_PREVIEW=library | detail xcrun simctl launch booted app.dongke.ios  # 动作库 / 动作详情
SIMCTL_CHILD_DK_PREVIEW=import SIMCTL_CHILD_DK_IMPORT_SAMPLE=1 xcrun simctl launch booted app.dongke.ios  # 直接看校对页（示例文本只预填，不自动识别）
SIMCTL_CHILD_DK_PREVIEW=import SIMCTL_CHILD_DK_IMPORT_PASTE='{"days":[{"day":"周一"' xcrun simctl launch booted app.dongke.ios  # 预填任意文本（验截断/超量提示）
SIMCTL_CHILD_DK_SEED_USER_EXERCISE=1 xcrun simctl launch booted app.dongke.ios   # 塞一个「我的动作」（农夫行走）
SIMCTL_CHILD_DK_PREVIEW=myexercise SIMCTL_CHILD_DK_SEED_USER_EXERCISE=1 xcrun simctl launch booted app.dongke.ios  # 我的动作详情
xcrun simctl spawn booted defaults write app.dongke.ios dk.alias.memo -dict "保加利亚分腿蹲" "squat"  # 预置别名记忆，验第三层
SIMCTL_CHILD_DK_SEED_AI=1 xcrun simctl launch booted app.dongke.ios   # 预置 AI 接口与假 Key（验已配置态）
SIMCTL_CHILD_DK_SEED_CHECKPOINT=1 xcrun simctl launch booted app.dongke.ios   # 预置一条断点，今日页出「上次训练没做完」
SIMCTL_CHILD_DK_ERASE_ALL=1 xcrun simctl launch booted app.dongke.ios   # 走一遍「清空全部数据」（下次裸启动应回到引导）
SIMCTL_CHILD_DK_PREVIEW=settings SIMCTL_CHILD_DK_SETTINGS_BOTTOM=1 xcrun simctl launch booted app.dongke.ios  # 设置页直接滚到底（关于 / 清空）
xcrun simctl io booted screenshot /tmp/shot.png
```

注意必须先 `terminate`：App 已在运行时 `launch` 不会重启进程，环境变量不生效。

玻璃分支判断是 `#available(iOS 26)`，因此**任何 ≥26 的运行时都走原生分支**；要验证回退观感只能用 `DK_FORCE_LEGACY_GLASS=1`，不要指望装 iOS 26 运行时能覆盖到。

## 6.2 AI 直连（BYOK）

用户自己填 `Base URL + Key`，App 只做「调用 + 解析」，不代管密钥、不自建后端。Key 走 Keychain（`AfterFirstUnlockThisDeviceOnly`），Base URL 与模型名走 UserDefaults。

| 层 | 文件 | 职责 |
|---|---|---|
| Core（可单测，只 import Foundation） | `AI/AIEndpoint` | Base URL 归一化：非 https 直接拒，末尾斜杠不产生双斜杠，已带 `/chat/completions` 不重复拼 |
| | `AI/AIPromptBuilder` | system prompt（内联 schema + 18 个 catalogId + 7 条硬规则）与 user brief（档案） |
| | `AI/ChatRequestBodyBuilder` | 请求体与 `response_format` 三级形态 |
| | `AI/AIResponseMapper` | HTTP 状态 + 正文 → `.content / .degrade / .failure` |
| | `AI/AIPlanInterpreter` | 模型输出 → `ParsedPlanDraft`（复用导入链路，不另开解析器） |
| | `AI/PlanSchemaJSON` | `docs/plan-schema.json` 的压缩副本（唯一真相仍是 docs 那份） |
| App（IO 层） | `Services/AIPlanClient` | **全仓唯一持有 `URLSession` 的类型**；三级降级 + 仅 429/5xx/超时各重试 1 次（退避 2 秒） |
| | `Services/KeychainService` / `AISettingsStore` | Keychain 读写；设置读写与 `isConfigured` 判定 |
| | `Features/Import/AIGenerateCard`、`Features/Settings/AISettingsCard` | 生成入口与配置表单 |

降级顺序固定：`json_schema(strict)` → `json_object` → 不带 `response_format`。判据是 **400 且正文提到 `response_format` / `json_schema` / `not supported`**；其它 400 不当降级信号，直接报错。三级都降完仍失败 → `serverError(400)`，文案引导改用粘贴导入。

验证「唯一网络出口」：`grep -rn "URLSession" --include=*.swift DongKe DongKeCore` 应当只命中 `Services/AIPlanClient.swift`。

改 schema 时同步 `PlanSchemaJSON`：测试守了两件事——`$defs` 恰好 6 个、18 个 catalogId 全部出现在 prompt 与 schema 文本里；drift 会红。

**未做**：401 / 429 / 超时的真实端点 E2E（本机沙箱出网白名单不放行任意外部域名）；Key 的「先验证再保存」也没做——保存不联网是刻意选择，401 时给「去改 Key」入口。

### 内置 Key（临时，上架前必须清）

`DongKeCore/AI/AIDefaults.swift` 从 `Bundle.main` 读 `ai-defaults.json`（由 `.env` 转换而来，**已被 gitignore**），用户没填 Key 时用它。三件事要记住：

1. **这是为「说一句就能用」做的临时通道**，不是长期方案。它让 F10「用户自填 Key」和 AC-18/AC-19 的「缺 Key」分支同时失效——`hasKey` 恒为真。
2. **JSON 文件随包分发，可以被 dump。** 上架前必须把 `ai-defaults.json` 从 bundle 里摘掉（或让 Key 字段为空），否则等于把 Key 送出去。
3. 判定链路：`AISettingsStore.usesBuiltInKey` = 用户没填 且 包内有 Key。清掉包内 Key 后这条自动变假，不用改代码。

**上架检查项：`sh ipa 解包后确认 Payload/DongKe.app/ai-defaults.json 不存在或 apiKey 为空`。**

## 6.3 训练执行的三条不变量

| 不变量 | 位置 | 破坏后的表现 |
|---|---|---|
| 每完成 / 降阶 / 跳过一组，都要同时写 `SetLogEntity` 与 `dk.workout.checkpoint` | `WorkoutSession.appendLog` → `saveCheckpoint` | 历史里降阶率恒 0；杀进程后断点丢一组 |
| 断点只在 **30 分钟内**、且 `stepIndex < totalSteps` 时可续；训练正常结束必须 `clear()` | `WorkoutResumePolicy.canResume` / `saveCheckpoint` | 昨天没做完的计划第二天还弹「继续训练」 |
| 休息的 `endAt` 是绝对时间；通知与触觉都由状态机的 effects 驱动，不由 View 自己计时 | `RestTimerStateMachine` → `syncRestNotification` → `Haptics.restFinished` | 锁屏回来倒计时跳变、或归零没声音 |

休息通知标识固定 `dk.rest.<sessionId>`（`RestNotificationBuilder.prefix`），排程前先清同前缀，绝不碰 `dk.plan.`。通知负载：训练提醒带 `dk.weekday`，休息通知带 `dk.dayIndex`，点击统一由 `NotificationRouter` 解成 `WorkoutDeepLink` 交给 AppShell。

**AC-10 / AC-14 的落地形态**（2026-10-23）：训练页在剂量下方直接显示动作库前两条 `cues`（自定义动作没有 cues 就整块不显示，不占位）；「这组做不动」先弹 `confirmationDialog` 问「减一半次数 / 减一半时间」（按 `target.type` 切文案），确认后才 `downgradeSet()`——只改本组、记降阶，后面照原计划。**不要再改回"点了就减半"**，AC-14 要求"点并选"。

## 6.4 清空全部数据

入口在设置页底部，走 `DataResetService.clearAll`：删五张表（SetLog / Session / Plan / Profile / UserExercise）→ 清 `dk.` 前缀的全部 UserDefaults → 删 Keychain 里的 AI Key → 取消 `dk.plan.` 与 `dk.rest.` 待触发通知。完成后 `AppShell.handleEraseAll` 重新 load 各 store 并弹回引导。

验证方式（模拟器可复现）：`DK_COMPLETE_ONBOARDING=1` 建数据 → 杀进程 → `DK_ERASE_ALL=1` 跑一次 → 杀进程 → 裸启动应回到引导第一屏。注意 `simctl` 有两台 booted 模拟器时一律**写 UDID**，`booted` 会解析到另一台。

## 6.5 文件拆分（2026-10-23）

> 2026-10-25 上限从 300 改到 **500**（ARCHITECTURE §4.3-1）。已经拆开的文件**不回并**——它们是按职责边界切的，不是为凑行数切的；回并只会把刚理清的主职责搅回去。新代码按 500 看。

SPEC §4「单文件 ≤300 行」已全量满足。拆分方式分两种，**都是纯移动、无行为改动**：

| 类型 | 做法 | 例子 |
|---|---|---|
| 多个并列视图 | 按类型边界切成独立文件 | `ExerciseLibraryView` → `UserExerciseDetailView` / `ExerciseDetailView`；`ImportView` → `PlanReviewView` / `PlanEditSheet`；`TodayView` → `TodayView+Cards` / `ProgressBar` |
| 单个大类型 | 用 `extension` 拆到 `+Flow` / `+State` / `+Dose` / `+Text` / `+Aliases` 等文件 | `WorkoutSession`、`DraftLineScanner`、`OnboardingView`、`PlanGenerator`（目录数据抽成 `PlanCatalog`） |

**代价（必须知道）**：extension 分布在多个文件时，`private` 成员互不可见，所以被拆类型的部分成员从 `private` 放宽成了模块内可见（如 `TodayView.store`、`OnboardingView.draft/step`、`WorkoutSession.logs/rest`）。这是模块内部可见性，不对外暴露；但**别再往这些类型上加新的公开面**，要加就加在新的 extension 文件里。

**仍欠**：无。字号已在 §6.8 收口。

## 6.8 字号与 Dynamic Type（2026-10-23）

全仓 `.font(.system(size:))` 只有一处，就在 `DongKe/DesignSystem/Typography.swift` 的 `Typography.timer`（88pt，design-tokens 允许的唯一自定尺寸）。其余一律走 `Typography` 的语义常量，底层全是系统文本样式，所以自动跟随 Dynamic Type。

| 令牌 | 系统样式 | 用在哪 |
|---|---|---|
| `pageTitle` | largeTitle + bold | 今日 / 计划 / 记录三个页标题 |
| `actionTitle` | title + semibold | 总结页主结论、引导问句 |
| `detailTitle` | title2 + semibold | 卡内大字（动作名、百分比）、校对页标题 |
| `buttonLabel` | body + semibold | 按钮文字、导航栏动作 |
| `rowTitle` / `cardTitle` | callout + medium / semibold | 设置行、列表行 / 卡片标题 |
| `body` / `secondary` / `meta` | body / subheadline / footnote | 正文 / 辅助 / 元数据 |
| `micro` / `capsLabel` | caption / caption2 + semibold | 徽标、英文小标签 |
| `monoInput` | subheadline + monospaced | 粘贴框、接口输入框 |
| `bigNumber` | largeTitle + semibold + monospaced | 完成率、连续天数等主数字 |
| `timer` | 88pt + light + monospaced | 休息倒计时（唯一自定尺寸） |

**偏离一处，已决定并记录**：`typography.style.pageTitle` 在 token 里写 `.title2`（22pt），但已验收的三个页标题一直是 34pt bold，降到 22 会让页面失去标题层级。实现保留 largeTitle（34pt），换字号体系时**不要"按 token 改小"**，否则三个页标题会一起缩水。

**Dynamic Type 配套改动**：三个页签（今日 / 计划 / 记录）都套了 `ScrollView` + `contentMargins(.bottom, 96)`，否则 AX 字号下内容被底部页签岛永久压住、滚不到；总结页改成 `GeometryReader + ScrollView`（默认字号下仍垂直居中，超出可滚）；训练页组数行合并成单个 `Text` 插值并加 `fixedSize(horizontal: false, vertical: true)`，`结束` 按钮从固定 52pt 宽改成 `minWidth` + `fixedSize`（AX3 下原本被压成省略号）；休息倒计时补 `accessibilityLabel("休息剩余")` + 按 10 秒取整的 `accessibilityValue`，并封顶 `dynamicTypeSize(...accessibility2)`。

AX3（`xcrun simctl ui <udid> content_size accessibility-extra-extra-extra-large`）已逐页截图核对：训练页三项核心信息、总结页圆环与统计、三个页签的行文字均无截断、无省略号。

## 6.9 完成口径（2026-10-23）

「今天算不算练过」只有一个判据：`SessionRecordSummary.isCompleted`（`completedSets >= plannedSets`；降阶计入完成、跳过不计）。连续天数与「本周 N/3」都按**完成过的天**去重统计——做一半既不加连续，也不占周目标。

| 位置 | 唯一实现 | 说明 |
|---|---|---|
| 比率与截断 | `HistoryStats.rate(_:of:)` | 分母 ≤0 返回 nil，结果夹在 0…1；`SessionSummary`（记录页）与 `SessionRecap`（总结页）都调它，页面不再自己除 |
| 连续天数 | `HistoryStats.streak` | 只认完成日；今天还没完成时从昨天回溯 |
| 本周完成 | `HistoryStats.completedDaysThisWeek` | 只数本周内的完成日；同一天练两次算一天 |

`CompletionRateCalculator` 已删除：它和 `HistoryStats` 是两套口径（阈值 0.8 vs 全部完成），且 App 里零调用，是死代码。AC-17 要的是「完成当天全部组」，以 SPEC 为准。**不要再引入第二套 streak / 周计数**——别名表两份已经出过一次事。

## 6.10 解析与拆解的边界用例（2026-10-23）

三个 mock 用例文件按管线分段，输入全是手写字符串常量，不读磁盘、不联网：

| 文件 | 覆盖 |
|---|---|
| `LineScanEdgeCaseTests` | 全角数字、中文数字、小数休息、`12次×4组`、`3x12`、每侧、距离/时长、重量、一行多动作、超级组、Markdown 勾选框/列表/分隔线、注意事项、标题、CRLF |
| `JSONPayloadEdgeCaseTests` | 围栏 + 前后散文、顶层数组、weeks 嵌套、尾随逗号、字符串数字、区间次数、null reps、中文字段名、缺 restSec、3 天 vs 7 天、空容器、全角引号/冒号、BOM、组数 0 |
| `PlanStructureEdgeCaseTests` | 五种星期写法、没写星期按顺序补、第八天丢弃、循环区块、静力默认 30 秒、`custom_` slug、我的动作补剂量、默认 cautions、daysPerWeek、估算时长、itemId、默认休息 |

这批用例顺带修掉五个真问题（都是「静默算错」而不是报错）：

1. 全角数字 `４组×１２次` 读不出剂量 → 自由文本入口先做 `TextNormalization.halfWidthDigits`。
2. 中文数字 `四组十二次` 读不出 → 同一入口 `chineseNumerals`，**只转换紧跟「组/轮/次/秒/分钟/分」的数字**，避免把动作名里的数字改坏。
3. `休息1.5分钟` 被算成 **1 秒** → 组间休息与时长正则改吃小数，分钟乘 60 后四舍五入。
4. `- [ ] 深蹲 3×12` 被 `[ ]` 骗进 JSON 分支、报「结构不符」 → 提取器只在数组里真有对象时才当 JSON。
5. 代码围栏 / 前后带散文的**通用 JSON** 解析不了（提取到的正文没被复用）→ `PlanImportService` 三档解码统一用提取结果；全角引号、全角冒号逗号只在 JSON 解析失败后做一次「引号感知」修复，`usable()` 先试原样解析。

**已知边界（测试里明写为当前行为）**：只有动作名、剂量全无、别名也查不到的行会被整行丢掉（`周一 壶铃摆动` → 无计划）。这与「我的动作不参与行检测」是同一处遗留。

## 6.11 不完整与过量输入（2026-10-23）

粘贴内容只有两种坏法：**没粘完**和**粘太多**。判据放在 Import 链路最外层，先挡再解析。

| 输入 | 规则 | 用户看到 |
|---|---|---|
| 超过 64KB | 直接拒绝 | 「内容超过 64KB，请只粘贴计划本身」 |
| 超过 500 行（只按第一周计） | 直接拒绝 | 「内容太多（超过 500 行），先只粘贴一周的计划」 |
| 像 JSON 但括号/围栏没闭合 | 不落到自由文本 | 「像是 JSON，但没粘完整」 |
| 多周计划（`第 2 周` / `Week 2` 起） | 只保留第 1 周，后面整段丢弃 | 假设里写「只保留第 1 周」 |
| `Day 8` / `第 8 天` 等超出一周的日子 | 当额外一天解析，排不下就丢 | 假设里写「多出的 N 个动作已略去」 |
| 同一天里完全相同的动作 | 只留第一次 | 假设里写「N 个动作完全重复」 |
| 单日超过 20 个动作 | 校验报错 | 「动作过多，先只保留一周的计划」 |
| 只有标题 / 只有注意事项 / 空内容 | 不生成计划 | 「未能从这段内容里识别出动作」 |

判定细节：

- 行数护栏按**第一周之前的行**算：600 行的 6 周计划不会被误杀（`PlanImportService` 与 `DraftLineScanner` 共用 `weekNumber`）。
- 周标题只在整行就是 `第 N 周` / `Week N` 时才算；`增肌计划 第一周` 仍是标题。只有粘贴从「第 2 周」开始时，才把它当第一周保留。
- 重复折叠的判据是「归一化动作名 + catalogId + 组数 + 次数 + 类型 + 每侧」，**剂量不同不算重复**，`哑铃划船 3×12` 与 `弹力带划船 3×12` 也不会被合并。
- 截断判定：以 `{`、`[{` 开头，或以 ``` 开头且正文含 `{`，或正文含 `"days"` / `schemaVersion`。围栏里是纯文本时仍走自由文本。
- 这些规则都锁在 `IncompleteImportTests` / `OversizedImportTests` 里，stub 构造器在 `ImportStubs.swift`（`day` / `week` / `repeated` / `exercises(count:)` / `genericJSON`）。

## 6.12 动作名词与单位名词（2026-10-23）

`ExerciseAliasResolver.aliases` 仍是唯一别名表。这次把它当「名词 → catalogId」的字典来测，而不是只测几条样例。

| 层 | 规则 | 位置 |
|---|---|---|
| 同义名 | 每个内置动作 ≥3 个叫法（口语 / 器械 / 英文），自己的名字必须认得出自己 | `ExerciseNounTests` |
| 变式 | 带限定词（杠铃 / 箱式 / 保加利亚 / 跪姿 / 钻石 / 坐姿 / 俯身 / 反向 / 跳 / 机…）命中时**不否决**，只打橙标 | `modifiers` |
| 易混 | `靠墙深蹲 → 靠墙静蹲`、`对侧支撑 → 鸟狗`、`侧身平板 / 侧平板 → 侧平板`；`仰卧起坐` 不并入 `卷腹`；`划船机` 带「机」标 | `ConfusableNounTests` |
| 库外 | 卧推 / 硬拉 / 腿举 / 引体向上 / 二头弯举 / 侧平举 / 臀推…一律保持 custom，不硬塞 | 同上 |
| 繁体 | `啞鈴划船 / 靠牆靜蹲 / 側平板支撐 / 開合跳 / 俄羅斯轉體 / 捲腹 / 俯臥撐` 先归一再匹配（展示也归一） | `TextNormalization.traditionalMap` |
| 单位 | 次数：次 / 下 / `个`（仅当同一行写了组数）；时长：秒 / s / S / 分钟 / min；距离：米 / 公里 / km | `DraftLineScanner+Dose` |
| 星期 | 周 / 星期 / 礼拜 + 一~日/天；Mon / Monday / Tues / Thurs…；Day N；第 N 天 | `DraftLineScanner+Text` |

两条不变量由测试守着：**别名表自洽**（每条别名命中自己声明的 id、没有同名两投）与**覆盖**（18 个 id 各 ≥3 个叫法、别名 id 全部存在于动作库）。

**坑一**：`个` 不能无条件当次数——「今天 5 个动作」是标题，不是一组 5 个；所以只在同一行已经有「组」时才吃 `N 个`。
**坑二**：繁体只收了动作名与单位会用到的三十来个字，不是完整 OpenCC；没收录的字会落回 custom，不会乱配。
**坑三**：`修饰词否决` 的顺序是先精确匹配、再按长度取包含匹配，所以新增短别名（`下蹲`、`旋体`）不会抢走长别名（`靠墙深蹲`、`俄罗斯旋体`）。

## 6.6 UI 测试已取消（2026-10-25，取代原 6.6）

2026-10-23 建过一个 `DongKeUITests` 目标（643 行、约 21 条用例，覆盖引导 / 导入 / 训练 / 设置四条链路）。2026-10-25 **整体删除**：目标、目录、连同 `scripts/test-scope.sh` 一起删掉——那个脚本存在的唯一目的就是判断「要不要跑 UI」，UI 没了它也就没了。

删它的理由不是「不重要」，是**反馈速度不匹配**：一轮六分钟，拿到的是布局与命中区回归这类「改完就想立刻知道」的信号。用六分钟的循环去验一个本该三秒知道的事，最后一定会被绕过——事实也是被绕过（连续两轮在跑之前被叫停）。

替代不是「不验」，是换三处：

| 原来靠 UI 测试 | 现在靠什么 |
|---|---|
| 命中区够不够大 | `PressableGlassStyle` 统一加 `.contentShape`（§6.22）；新按钮不直接用 `.buttonStyle(.plain)` 配 `Text` + `frame` |
| 文案与控件的对应 | 文案常量在 Core，取值进单测；视图只排版 |
| 主链路能不能走通 | 每次发布前人工走查三条（ARCHITECTURE §15.3） |

`Shared/A11yIdentifiers.swift` **保留**。视图仍在用它设 `accessibilityIdentifier`，那是 VoiceOver 的词汇；去掉它等于为了让自动化闭嘴而牺牲可访问性。

**将来若要恢复**：`git log --diff-filter=D -- DongKeUITests` 能找到删除那次提交，643 行原样可取回。恢复前先回答一个问题——**这次是给谁看、多久跑一次**；答不上来就别恢复。

### 2026-11-18 恢复了一条

恢复的不是原来那 21 条，只有一条：`testWeightSurvivesRelaunch` —— 加一档重量、完成一组、杀掉重进，断言剂量行回到上次用的重量。

- **给谁看**：改 `DongKe/Data/Persistence` 或 `DongKe/Features/Workout` 的人，加发布前一次。
- **多久跑一次**：不进默认测试。`scripts/ui-test.sh` 单独跑，实测 39 秒（编译约 20 秒 + 用例约 19 秒）。
- **为什么是它**：`SetLog → SetLogEntity → SQLite → 重开 → PersonalRecords → 训练页` 这条链，`DongKeCoreTests` 一条都碰不到。
- **不测什么**：布局、命中区、文案、引导、导入、播报——这些仍走 `PressableGlassStyle` + 人工走查。
- **调试钩子**：`DK_SKIP_ONBOARDING=1`（跳过引导）、`DK_WORKOUT_LOAD=1`（`DK_PREVIEW=workout` 时跳到第一个负重动作）、`DK_SWAP_FIRST=1`（先换掉第一个动作）。都在 `#if DEBUG` 里，发布构建没有这个分支。
- **首次进训练页会弹「重量档位」**，UI 测试必须带 `-dk.load.rackAsked YES` 启动参数把它按住，否则面板挡住训练页（2026-11-18 加的）。
- **它不是幂等断言**：测试比较的是「加完之后的剂量行」与「重开后的剂量行」，不写死 8kg——写死的话第二次跑就会因为上一次落库的重量而失败（第一次真踩了）。
- **如果它开始 flaky**：删掉，不要加超时。误报的测试会教会人不信测试。

## 6.7 引导不再是全屏弹层（2026-10-23）

原来的 `AppShell` 同时挂了两个 `fullScreenCover`（引导 + 训练），SwiftUI 只认先注册的那个，**训练页永远弹不出来**（点「开始训练」毫无反应）。现在引导挪到 `RootView`：`profileStore.hasOnboarded == false` 就直接渲染 `OnboardingView`，否则渲染 `AppShell`。清空数据后 `profileStore.load()` 变空，根视图自动切回引导，不需要额外的状态位。

`AppShell` 里因此只剩一个 `fullScreenCover(item: $session)`。**别再加第二个全屏弹层到这个视图上。**

## 6.13 AI 真实链路实测（2026-10-24）

`.env.example` 里曾放真实 Key，已拆成 `.env`（600，gitignore）+ 占位示例。变量统一为 `DEEPSEEK_API_KEY` / `DEEPSEEK_BASE_URL` / `DEEPSEEK_MODEL`，模型 `deepseek-flash`。

两条复现路径：

- `scripts/ai-smoke.sh "重点练手臂"`：`swiftc` 编译 `DongKeCore` + `Tools/AISmoke`，直接跑 `AIPromptBuilder → ChatRequestBodyBuilder → AIResponseMapper → AIPlanInterpreter`，不依赖模拟器。
- `scripts/ai-sim.sh [UDID]`：把 `.env` 经 `SIMCTL_CHILD_DK_AI_*` 注入 App（仅 DEBUG），`DK_AI_AUTOGEN=1` 自动触发一次生成，停在核对页。

实测（deepseek-flash）：

- `json_schema` 返回 400 `This response_format type is unavailable now`，命中 `AIResponseMapper` 的降级条件 → `json_object` 成功；三级降级顺序不用改。
- 3 天计划 23–29 秒、17–23KB；App 内同样在 60 秒超时内完成。
- 首版一天 9–12 个动作、3 天 57 组，30 分钟装不下 → `AIPromptBuilder.userBrief` 增加每日上限：动作 ≤ `sessionMinutes/5`（30 分钟 = 6）、组数 ≤ `sessionMinutes/2`（= 15），并要求估算时长落在 ±15%。复测 18 动作 / 45 组。
- 截图：`docs/design/2026-10-22-liquid-glass/shots/t36-ai-deepseek-live.png`。

**注意**：`.env` 不进仓；`DK_AI_*` 只在 DEBUG 生效，且会把 Key 写进模拟器钥匙串。换 Key 或换机器时去设置页「清除 Key」。

## 6.14 一句话意图 PlanBrief（2026-10-24）

`PlanBrief` 是「用户说的一句话」与「档案」之间的中间层：解析器只产出**可选覆盖**，没说的字段一律 `nil`；`resolved(against:)` 才把 `nil` 回落档案，并算出本次的 `maxExercises` / `maxSets`。

- 输入归一：`TextNormalization` 增补了 `天`、`小时` 两个单位，以及 `週/練/時/鐘/個/兩/傷` 七个繁体字。
- 星期解析是独立的，不复用 `DraftLineScanner.weekday(in:)`：后者只取第一个，而且会把「每周三天」读成周三。
- 频率与星期的歧义靠「先剔频率再解析星期」解决：`每/一 + 周 + 数字 + 天/次/练` 视为频率；`周一三五练` 是一串具体星期，不能剔。「每天 / 天天」也要先剔，否则会被读成两个周日。
- `每周三天` + `周一三五` 同时出现时，保留星期、丢弃天数；`resolved` 以星期为准。
- 「隔天」不硬换算成 3 天或 4 天，写进 `unparsed` 让确认页选。
- 测试 36 条（`PlanBriefParserTests` + `PlanBriefResolutionTests`）。

## 6.15 一句话生成：确认页与接线（2026-10-24）

流程现在是：句子 → `PlanBriefParser` → 「我理解为」确认页 → 可编辑 brief → `AIPromptBuilder` → `AIPlanClient`。

- `AIGenerateCard` 的句子输入绑定在 `ImportView` 的 `aiSentence`，所以「复制提示词」与生成用的是同一份 brief，不再各说一套。
- 确认页可改星期 / 时长 / 器械 / 目标；重点与避开只读；伤病与避开收进首屏约束卡；原话回显在标题下。
- 嵌套 sheet 里 `.sheet(isPresented:) + 可选值` 会偶发不弹出，**必须用 `.sheet(item:)`**。
- 底栏走 `safeAreaInset`；AX 字号下主/次按钮改成纵向堆叠，避免文字换行把底栏撑到半屏。
- 测试钩子：`DK_BRIEF_SAMPLE` 预填句子、`DK_BRIEF_CONFIRM=1` 直接开确认页、`DK_AI_FAKE=1` 跳过网络返回档案生成的计划。
- 测试 375 / UI 12；截图 `t37-brief-confirm.png`。

**关于 AX3**：确认页没有强制 AX3，`BriefConfirmView` 只是在系统字号本身是无障碍档时切换底栏布局。之前看到 AX3 是因为截图命令手动设了 `xcrun simctl ui <UDID> content_size accessibility-extra-extra-extra-large`；现已复位 `large`，并删掉本次的 AX3 截图。以后不再用 AX3 做常规验收。

## 6.16 复核 02–04：门禁与口径的修正（2026-10-24）

对 `524286a..f22843f`（三个提交）做了一次双轴复核（Standards / Spec），查出并修掉六处：

1. **`BriefConfirmView` 325 行**撞 §4.3 规则 1，门禁第 6 条非空。拆成 `BriefConfirmView.swift`（状态、`editedBrief`、`sourceText`）与 `BriefConfirmView+Sections.swift`（版式）。约定：跨文件扩展取用不到的成员不要写 `private`，跟 `TodayView+Cards` 一致。
2. **每日训练量上限有两套公式**，且 30 分钟时互斥：`maxExercises = minutes/5 = 6`、`maxSets = minutes/2 = 15`，而 6 个动作各 3 组就是 18 组。现在只有 `EffectivePlanBrief` 一处：先算 `maxSets`，再取 `maxExercises = maxSets/3`（夹 2…8）。30 分钟 = 5 个动作 / 15 组；20 分钟 = 3 / 10；60 分钟 = 8 / 30。`AIPromptBuilder` 不再自己算。
3. **`userBrief` 曾有两份实现**（`extraNote` 版与 `brief` 版）。只留 `brief` 版，`extraNote` 是 `PlanBrief(sentence:)` 的薄包装——注意这改了文案：`补充要求：X` 现在写作 `本次按用户原话生成` + `用户原话：X`。
4. **`AIPlanGenerating` 的两个便捷重载**默认 `memory: .empty, exercises: .empty`，等于把 04 刚修的「AI 路径无视别名记忆」重新打开，且零调用方。整段删除，协议只留全参版本。
5. **确认页的来源标签**原本读 `brief.overriddenFields`（解析结果），用户在页面上改完不重算，会把改过的值标成「沿用档案」。现在直接与档案比：星期 / 时长 / 器械 / 目标与档案一致才标「沿用档案」。
6. **`isVague` 只有测试在读**。确认页标题下加一句「没听出具体安排，下面按你的档案兜底，可以直接改」，让它真的被消费。

顺带收口：确认页按钮改走 `Typography.buttonLabel` / `Typography.secondary`（原来硬写 `.subheadline.weight(.semibold)` / `.footnote.weight(.medium)`，同屏三档字重且绕开 token），去掉 `lineLimit(1)`，「共 N 天」「N 分钟」补 `monospacedDigit`。

**门禁本身也修了两条**（已回写 `ARCHITECTURE.md` §4.3）：`systemName:` 那条会连 `Image(systemName: Icons.x)` 一起拦，永远非空等于失效，改为只查字面量；`UIPasteboard` 那条连写剪贴板也拦，但「复制提示词」没有替代 API，改为只拦读取（非 `= ` 赋值）。

**测试**：单测 375 → 376（新增一条 5…120 分钟全档位 `maxExercises × 3 ≤ maxSets` 不变量；两条旧断言随新公式调整），UI 12 条。

## 6.17 AI 传输层抽出 Core（2026-10-24）

HTTP 从 App 服务里挪进了 `DongKeCore/AI/AITransport.swift`：

```swift
let transport = AITransport.live()          // 或 AITransport(sender: { … })
let request = AITransport.Request(url:key:model:messages:)
let result = try await transport.generate(request)   // result.text / result.mode
```

- `sender: @Sendable (URLRequest) async throws -> Response` 是唯一注入点，`Response` 只带 `status` 与 `body`——测试不用拼 `HTTPURLResponse`，也不需要 `URLProtocol` 的全局注册表。
- `sleep` 同样可注入：重试退避是 2 秒，测试传 `.milliseconds(1)` 并记录调用次数，用来区分「重试了」和「没重试」。
- `AIPlanClient` 现在只剩三件事：读设置、组请求、把 `result.text` 交给 `AIPlanInterpreter`（带 `memory` / `exercises`）。`makeSession()` 挪到 `AITransport.makeSession()`，15s / 60s 超时与 ephemeral 配置不变。
- `Tools/AISmoke` 改吃同一个 `AITransport`，它自己那份降级环删掉了；顺带修掉那里「`interpret` 不传 memory / exercises」的隐患。

**已知边界**：`json_schema` 被拒后的降级不是无损的——DeepSeek 上 `json_object` 档不保证结构，仍由 `PlanValidator` 与校对页兜底。真实端点复测：400 降级 → 200，20.4 秒，2 天 14 个动作 33 组，落在新的 7 个动作 / 22 组上限内。

## 6.18 训练播报（2026-10-24）

三段式，判断全在 Core，App 只剩 AVFoundation 粘合：

| 层 | 文件 | 职责 |
|---|---|---|
| 文案 | `DongKeCore/Workout/WorkoutAnnouncement.swift`、`+Builder` | `WorkoutPlan` + `FlowStep` → 一句 ≤20 字的中文（实测 ≤4 秒） |
| 闸门 | `DongKeCore/Workout/SpeechCueCoordinator.swift` | 开关 / 前台 / VoiceOver 三条件 + 优先级；不可播时立刻停 |
| 出声 | `DongKe/Services/SystemSpeechRenderer.swift` | `AVSpeechSynthesizer`（已安装最高档中文音色，rate 0.5）+ 会话租约 |

- **闸门放 Core 的理由**：「什么时候不该说话」是产品规则，不该埋在 App 里靠手测。`SpeechCuePolicy` 三个布尔，配假 speaker 就能把让路、打断、恢复全测了。
- `.ambient` + `.mixWithOthers`：尊重静音键（图书馆里不会突然出声），代价是不 duck 音乐。
- 念完 / 取消时 `setActive(false, options: .notifyOthersOnDeactivation)`，不长期占着音频会话。
- 开关在设置页「语音提示」，默认关，键 `dk.voice.enabled`；持久化本身由 `VoiceSettingsStore` 的单测覆盖（原 UI 测试 `testSettingsVoiceTogglePersists` 已随 UI 目标删除，见 §6.6）。
- 文案预算按**秒**算：实测 4.0–4.3 字/秒，组开始最短也要 3.8 秒。字段口径见 ADR-0007 与 `WorkoutAnnouncement` 里的 `*Budget`；超预算先丢「共 N 组」，动作名与剂量最后才动。

**还没接的**：无——09 已把触发接进 `WorkoutSession`。剩下 `10 真机验收`。

## 6.19 播报挂进训练流程（2026-10-24）

```swift
session.voice = WorkoutVoiceSession(plan:dayIndex:coordinator:)   // WorkoutView.onAppear
voice.start() / stepChanged(to:) / restStarted(seconds:nextBlockTitle:) / restTick(secondsLeft:) / restFinished(nextStepIndex:) / finished(completedSets:)
```

挂钩点全在 `WorkoutSession` 的四个方法里，不在视图：`advance()`、`startRest()`、`refresh()`、`finish()`。这样按钮、通知深链、断点续练三条入口都覆盖到；挂 `onChange` 会漏掉通知触发的那两条。

- 倒数只在 `.running` 时 tick，靠 `lastCountdown` 去重（0.25s 一轮不会重复念「3」）；`restStarted` 重置，+15 秒后重新从 3 报。
- 跳过组走 `advance(silent: true)`；完成后 `finished()` 会把会话置为不再活跃，后续 step 不再出声。
- 总结页静音靠 `workoutBody` 的 `onDisappear`；`showsSummary` 时 `onAppear` 直接不启动。

**必须记住的坑**：`onAppear` 时 `UIApplication.shared.applicationState` **还不是 `.active`**，闸门会把第一句吞掉（第一次端到端就是这样零日志）。`VoiceService.activeCoordinator()` 现在显式按 `isForeground: true` 起步，之后交给 `scenePhase` 纠正。

**端到端自检**（假 speaker 写文件，不碰真音频）：

```bash
SIMCTL_CHILD_DK_COMPLETE_ONBOARDING=1 SIMCTL_CHILD_DK_PREVIEW=workout \
SIMCTL_CHILD_DK_VOICE_ENABLED=1 SIMCTL_CHILD_DK_VOICE_FAKE=1 \
xcrun simctl launch <UDID> app.dongke.ios
cat "$(xcrun simctl get_app_container <UDID> app.dongke.ios data)/tmp/dk-voice.log"
```

预期看到 `开始训练，共 9 组，3 个动作` 与 `俯卧撑，第 1 组，共 3 组，10 次`。`DK_VOICE_FAKE` 只替换 speaker，闸门与文案走真实代码。

## 6.20 语音输入：说一句填进输入框（2026-10-24）

```swift
SpeechTranscribing（Core 协议）
  → SystemSpeechTranscriber（App：SFSpeechRecognizer zh-CN + AVAudioEngine）
  → VoiceInputMachine（Core，@Observable，状态机 + 60 秒 / 200 字上限）
  → VoiceInputBar（麦克风按钮，挂在 AIGenerateCard 输入框下面）
```

- **两套权限折成五态**：`SpeechAuthorization` 把「语音识别」与「麦克风」并成一个枚举（`.speechDenied` / `.microphoneDenied` / `.restricted` / `.notDetermined` / `.authorized`）。文案只在 Core 写一次；`opensSettings` 只有权限类为真——「没听到」和「中断」不该把人送去设置页瞎点。
- **离线优先，联网先问**：`supportsOnDeviceRecognition` 为真时强制 `requiresOnDeviceRecognition = true`；为假时进 `.awaitingOnlineConsent`，说清「音频由 Apple 处理，本 App 不留录音」，同意才走在线。同意记在 `dk.voice.onlineConsent`，同意过就不再问第二次。
- **离线包缺失只有运行时才知道**：`supportsOnDeviceRecognition` 只是能力位，中文离线模型没下载时 `start` 会抛 `onDeviceUnavailable`。机器捕获后同样转成询问；已同意过的直接改走在线，不打断。
- **60 秒 / 200 字**：`tick()` 由视图每 250ms 调一次，到点自动收尾并保留已识别文本；超过 200 字时置 `didHitLengthLimit`，`capHint` 换成「已到上限」。标记跟着最新结果走——识别器自己修正回短句时提示要消失。
- **不打断音乐**：录音用 `.record` + `.mixWithOthers`，结束时 `setActive(false, options: .notifyOthersOnDeactivation)`。

**必须记住的坑**：`SFSpeechRecognizer` 的 partial 是**全量替换**，不是增量追加。写 `+=` 会得到「想在家想在家增肌」。

**测法**：

| 层 | 手段 |
|---|---|
| 状态机 | `FakeSpeechTranscriber` + `VoiceTestClock`（42 条）：授权五态、部分结果、超时、空结果、超长截断、在线同意、运行时降级、重复点按 |
| UI | `DK_VOICE_TRANSCRIPT` 注入一句话（3 条）：回填、权限拒绝给「去设置」、离线缺失先问再回填 |

`DK_VOICE_STUB` 可取 `denySpeech` / `denyMic` / `restricted` / `onDeviceMissing` / `empty` / `stall`。系统转写器的错误映射只认两件事：`wasOnDevice` 与 `kAFAssistantErrorDomain` / `kLSRErrorDomain` 的 1101 / 1107。

**还没接的**：真机上的中文离线识别、蓝牙耳机拾音、来电打断——归 10 验收清单。

## 6.21 测试范围：只有一个目标（2026-10-25，取代 2026-10-24 版）

**改完就跑单测，没有第二档。**

```bash
xcodebuild -project DongKe.xcodeproj -scheme DongKe \
  -destination 'platform=iOS Simulator,id=D16A8318-973E-45CE-936B-94F5FFE3E0EC' \
  -derivedDataPath /tmp/dk-solo \
  OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -disable-sandbox' \
  build-for-testing
```

再单独跑 `test-without-building -only-testing:DongKeCoreTests`，外面包一层 Python 超时（§6.25）。

原来的 `scripts/test-scope.sh`（判定 none / core / ui 三档）**随 UI 测试一起删除**。它存在的目的是回答「这次要不要陪跑 UI」，UI 没了，它剩下的只是一个会过期的分类器——每加一个新目录就得记得改 `UI_PATTERNS`，忘了它就把改动判成 `core` 然后静默跳过。

**一条留下的判断**：改了 `DongKe/Services`（`AIPlanClient`、`VoiceService`、`SystemSpeechTranscriber`）而单测覆盖不到的行为，**自己上模拟器点一遍**。不是跑套件，是点那一个功能。这些地方没有自动化兜底，这是已知缺口，写在明处好过假装被覆盖。

纯文档改动一档都不跑，但仍要过 ARCHITECTURE §4.3 的 grep 门禁。

`#if DEBUG` 里那几个 `DK_*` 环境变量（`DK_COMPLETE_ONBOARDING` 跳过引导、`DK_PROFILE_INJURIES` 预置不适部位、`DK_SEED_USER_EXERCISE` 预置自定义动作、`DK_VOICE_*` 语音桩）**保留，但改性质**：以前是自动化钩子，现在是**人工走查钩子**——上模拟器点一遍时用它跳过准备工作。`DK_UI_TEST`（内存库 + 清空 UserDefaults）已删，它只为自动化存在。

## 6.22 按钮命中区：字上能点，字外点不动（2026-10-24）

现象：休息日的「提前练一次」只有点到文字才进得去，点按钮左右两侧的空白没反应。

根因在 SwiftUI 的命中测试规则——**`Text` 的可点区域就是字形本身**。`frame(maxWidth: .infinity)` 只改布局（让文字居中、让父容器知道要撑满），**不会扩大命中区**；`background` 同理，画得出但点不到。按钮看着有 334×52，实际能接住点击的只有中间那块字。

修法：`.contentShape(Rectangle())`。它不改外观，只告诉命中测试「整块都算我」。

- **统一收口在 `PressableGlassStyle`**（`DongKe/DesignSystem/GlassSurface.swift`）：21 处共用按钮样式的地方一次修好。
- 另有 9 处硬编码按钮（`TodayView` 设置与提醒、`WorkoutView` 关闭与结束、`OnboardingControls` ±、`BriefConfirmView+Sections` 胶囊与次按钮、`ImportView` 手动添加、`OnboardingView` 跳过）逐个补 `.contentShape`。

回头检查同类问题的三条经验：

1. **不要按视图结构扫遮挡**。`allElementsBoundByIndex` 会把按钮里的 `Text`、祖先容器都算成「压在上面」，误报一堆。
2. **直接量命中区**。`element.frame` 打印出来对比按钮视觉尺寸，差一大截就是没加 `contentShape`。
3. **UI 测试已取消（§6.6）**，这条自查现在只能靠人：改完按钮在模拟器上点一次字的边缘。代价是漏检，换来的是不必为一次点击等六分钟。

新加的按钮一律走 `PressableGlassStyle`，别直接用 `.buttonStyle(.plain)` 配 `Text` + `frame`。

## 6.23 播报文案与训练计划对齐（2026-10-24）

播报是系统 TTS 实时拼字，没有预录音频（唯一出声点 `DongKe/Services/SystemSpeechAnnouncer.swift`）。之前的文案与计划字段对不上，改了四处口径：

| 改前 | 问题 | 改后 |
|---|---|---|
| `开始训练，居家减脂 · 4 周，共 9 组` | 报的是整份计划名，不是今天练什么 | `开始训练，上肢与核心，3 个动作，共 9 组`（2026-10-25 起主题名也去掉了，见下） |
| `第 1 组，共 3 组，俯卧撑，10 次` | 循环里每轮都从第 1 组重来 | `俯卧撑，第 1 组，共 3 组，10 次` |
| 循环 3 轮 × 2 组时报「共 2 组」 | 实际要做 6 组 | 组序按动作累计，报「第 5 组，共 6 组」 |
| `休息 90 秒，接下来：主训练` | 报区块名，听着不知道下一组做什么 | `休息，1 分 30 秒，接下来：平板支撑，40 秒` |

**2026-10-25 增补：开场不再念当天主题。** 音条上线后，主题名（AI 生成、无界）是唯一无法预录的字段，留着它整句就得回落系统 TTS，一节课里会出现两种音色。现在是 `开始训练，共 9 组，3 个动作`。理由与守卫测试见 ADR-0007「播报里不得出现自由文本」。

三条口径（改代码前先看这个）：

1. **「组」只在两个尺度上出现**：开始语是全天总量，每组是**该动作的累计**序号。同一句话里不混用。
2. **动作名前置**。`俯卧撑，第 2 组，共 3 组，10 次`——连着听时先知道做什么，不会把「第 1 组」误听成全天进度。
3. **跨区块休息报下一个动作，不是区块名**。区块名对训练中的人没有动作价值。

循环 / 超级组的累计口径同时改了 `WorkoutFlowModel`（`setIndex` 与 `setCounts`）与 `WorkoutAnnouncementBuilder`，UI 的「第 N 组 / 共 M 组」跟着一起变——两边共用同一份口径，不会界面一套、播报另一套。

核对工具：`scripts/voice-dump.sh`，直接编译 `DongKeCore` 打印三种计划形态的完整播报序列，改文案后必跑。

```bash
scripts/voice-dump.sh                        # 用已编译的二进制
DK_VOICE_DUMP_REBUILD=1 scripts/voice-dump.sh # 强制重编
```

## 6.24 AppIcon 与隐私清单（2026-10-24）

上架（甚至 TestFlight / Archive）前必须有的两件，之前一直缺：

**`DongKe/Assets.xcassets`**：目前只有 `AppIcon.appiconset`，单张 1024×1024（Xcode 会自己生成各档尺寸）。主题是「AI 制定 → 按它执行」：青绿渐变底（`Theme.tint` / `Theme.tintDark` 同款色值）+ 三行清单（首行打勾 = 正在执行）+ 右上角火花（AI 生成的标记）+ 背景一道极淡的进度环。60px 小尺寸下三行与火花仍可辨。嫌不好看就换 PNG，**名字和 `Contents.json` 别动**；要重渲改 `Tools/IconRender/main.swift` 后：

```bash
swiftc -O -o /tmp/icon-render Tools/IconRender/main.swift
/tmp/icon-render DongKe/Assets.xcassets/AppIcon.appiconset/AppIcon-1024.png
```

**出口合规**：`INFOPLIST_KEY_ITSAppUsesNonExemptEncryption = NO`（`project.yml`）。App 只用系统 HTTPS/TLS 访问用户自配的 AI 端点，不含自有或强加密，属于标准豁免，不用每年交年度自查报告。**若将来引入自研加密（如自定义协议加密层），这条要改回并补申报。**

**`DongKe/PrivacyInfo.xcprivacy`**：Apple 2024 起强制。申报了两条——

| 项 | 值 | 为什么 |
|---|---|---|
| `NSPrivacyAccessedAPITypes` | `UserDefaults` + 理由 `CA92.1` | 断点续练、别名记忆、播报开关都存 UserDefaults，只读本 App 自己的数据 |
| `NSPrivacyCollectedDataTypes` | `UserContent`（不关联身份、不用于追踪、目的 `AppFunctionality`） | 一句话生成的句子会发到**用户自己填的** AI 端点。训练记录、档案只存本机 SwiftData，不发出去，所以不申报 |

`NSPrivacyTracking` 为 false，`NSPrivacyTrackingDomains` 为空——没有任何追踪。

**两条要人工过目**：一是 UserContent 这条申报的是「会发到用户自配端点」，如果将来加了自家服务端或统计 SDK，这条要跟着改；二是 App Store Connect 的「App 隐私」营养标签要和这份清单口径一致，别一边说收一边说不收。

## 6.25 跑测试必须用 Python 包一层（2026-10-24）

**症状**：`xcodebuild ... test` 把测试全跑完了，进程却不退出，无限打印

```
IDESchemeActionSDKRecord: operatingSystemBuild ... invalidDigitCount(94232)
```

测试其实 3 秒就跑完了，日志里 `Test run with 519 tests` 也在，但 `xcodebuild` 永远挂着。**Xcode 27 解析 5 位 build 号失败后进入死循环**，与本项目代码无关。

**不要做的事**：

- 别用 `timeout 200 xcodebuild ...` —— macOS 没有 GNU `timeout`，报 `command not found`，然后 grep 拿到空输出，**很容易被误读成「测试通过」**
- 别因为「卡住」就怀疑模拟器、重启模拟器、重装 App——那是把工具链问题当环境问题
- 别只看 `grep -c "error:"` 等于 0 就收工

**做法**：分两步 + Python 控进程 + 从日志判读。

```bash
# ① 单独编译测试包（这条会正常退出）
xcodebuild -project DongKe.xcodeproj -scheme DongKe \
  -destination 'id=D16A8318-973E-45CE-936B-94F5FFE3E0EC' \
  -derivedDataPath /tmp/dk-solo build-for-testing \
  OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -disable-sandbox' 2>&1 | grep -E "error:|BUILD"
```

`-disable-sandbox` 在 Xcode 27.1 上是**必需**的，不是保险：缺了它，所有 `@Observable` 都报 `swift-plugin-server produced malformed response`。见项目记忆 2026-10-25。

```python
# ② Python 跑、超时 kill、结果从日志读
import subprocess
cmd = ["xcodebuild", "-project", "DongKe.xcodeproj", "-scheme", "DongKe",
       "-destination", "id=D16A8318-973E-45CE-936B-94F5FFE3E0EC",
       "-derivedDataPath", "DerivedData",
       "-only-testing:DongKeCoreTests", "test-without-building"]
with open('/tmp/dktest.log', 'w') as f:
    p = subprocess.Popen(cmd, stdout=f, stderr=subprocess.STDOUT)
    try:
        p.wait(timeout=90); print("正常退出", p.returncode)
    except subprocess.TimeoutExpired:
        p.kill(); p.wait(); print("超时结束（日志已保留）")
```

```bash
# ③ 判读只认这三行，不认退出码
grep -E "Test run with|✘ Test \".*\" failed|error:" /tmp/dktest.log | tail -15
```

**为什么这招管用**：`test-without-building` 省掉了编译期，从启动到跑完不到 10 秒；90 秒够它跑完，也够在卡死时及时止损。`kill()` 之后再读日志，日志已经落盘，结果完整。

**`OTHER_SWIFT_FLAGS=-disable-sandbox` 不是可选项**（2026-10-24 复测）。省掉它，`DongKeCore` 会报一串：

```
external macro implementation type 'ObservationMacros.ObservableMacro' could not be found for macro 'Observable()';
'/Applications/Xcode.app/.../swift-plugin-server' produced malformed response
```

出处是 `VoiceInputMachine.swift` 的 `@Observable`。**绕过外层沙盒重跑同样失败**——挡的是 Swift 宏插件自己的 `sandbox-exec`，不是 WorkBuddy 的沙盒。所以别再往「权限」方向查，直接加参数。

**为什么值得固化成规定**：这次排查花了三轮才定位——先怀疑模拟器（重启了一次）、再怀疑 `timeout`、最后才想到是 xcodebuild 自己在刷日志。**同一个「卡住」对应四种原因，它就不是判据**。规矩定在这里，下次直接照抄，不再重新怀疑一遍。

同一套写法推广到所有会挂住的长命令：`xcrun simctl`、真机 `devicectl`、`swift test`。

## 6.26 动作图示的真实来源（2026-10-24）

**`ARCHITECTURE.md` §12 写的「自绘参数化骨架」不是现在的实现**，别照那节去做。实际用的是开源 SVG 素材转 path，那节留作早期方案存档。

| 项 | 事实 |
|---|---|
| 素材源 | [bryllim/workout-guide](https://github.com/bryllim/workout-guide)，源自 Everkinetic，**CC BY-SA 4.0** |
| 本地副本 | `.scratch/figure-and-glass/assets/workout-guide-main/packages/workout-guide/assets`（302 个动作，每个 3 帧） |
| 生成器 | `.scratch/figure-and-glass/tools/gen_figures.py`，**手工跑，不进构建** |
| 产物 | `DongKeCore/Figure/GeneratedFigureData.swift`（3MB，已入库，别手改） |
| 覆盖 | 动作库 39 个 → **31 个有专属图**，8 个回落到 `_generic` |

补一个动作的图示，只需在 `gen_figures.py` 的 `MAPPING` 加一行 `catalogId: 上游 slug`，然后：

```bash
python3 .scratch/figure-and-glass/tools/gen_figures.py
```

**slug 必须按名字在 302 个目录里搜出来核对，不能凭中文名猜。** 这次就有两条踩坑：

| 踩的坑 | 实际 | 后果 |
|---|---|---|
| `march_in_place`（原地踏步）→ `walking` | 素材画的是**跑步机** | 客厅原地踏步的用户看到跑步机会以为走错页面，已撤回 |
| `hamstring_stretch`（腘绳肌拉伸） | 素材是**站姿脚放高处**，不是坐姿 | 文字已改成站姿，图示是权威、文字服从它 |

### 八个没有素材的动作

`hip_circle` / `scapular_circle` / `ankle_circle` / `neck_stretch` / `thread_needle` / `back_stretch` / `dumbbell_floor_press` / `march_in_place`。302 个素材里用宽泛关键词（neck / trap / circle / floor / thread / march）全搜过，确实没有。

**不要用近似素材顶替**：这 8 个里每一个的"最近候选"都会传达错误姿势（跑步机、卧推图给地板卧推、婴儿式给仰卧抱膝）。

**也不要手绘。** 做过样张对比，手绘线稿与 Everkinetic 的精细解剖图差一个量级，同屏会出现两套视觉语言，用户会认为 app 没做完。真要补只有两条路：找同源素材，或者按 `FIGURE-STYLE.md` §2.1 的实测常数描线复刻。**「Everkinetic 完整库比 bryllim 大」这个期待已经证伪**——根目录的 `everkinetic-data/` 就是那个「完整库」，277 个动作，是 bryllim 的上游 raster 母本；8 个缺图一个也补不上（见 `FIGURE-STYLE.md` §6）。

UI 上的处理：`FigureLibrary.hasArtwork(for:)` 返回 false 时，详情页写「这个动作暂时没有示意图，按下面的要点做」，不再写「轻点图示可播放」。

根目录的 `everkinetic-data/`（27 MB）**不入库**，已写进 `.gitignore`：它是离线参考，不是 App 资源。仓库自带的 LICENSE 是 GPL-3.0，而上游 `everkinetic/data` 才是 CC BY-SA 4.0——**别把原始文件复制进 bundle**。要矢量就去上游的 `dist/svg/`。

## 6.27 动作 id 合并表（2026-10-24）

**为什么现在就要有**：动作库 39 → 几百，id 一定会动。改一个 id，`planJSON` 里的 `catalogId`、`AliasMemory` 里的记忆、`regressionId` 三处会静默指向不存在的条目——不崩、不报错，只是详情页打不开、图示退占位、低阶替代点了没反应。这类问题上线后才被发现，代价最高。

**做法**：`DongKeCore/Models/ExerciseMergeMap.swift`。语义是「旧 id 折到现存 id」，当前表为空，等真改 id 时再补。

三处与参考实现（GymMane 的 `kMergedExercises`）不同，都是踩过它的问题：

| | GymMane | 我们 |
|---|---|---|
| 链式 A→B→C | 只查一层，A 停在 B | init 时算好闭包，A 直接到 C |
| 成环 A→B→A | 不检测（靠人工保证扁平） | 原样返回 + `cycles` 报出 |
| 批量去重 | 遍历时顺手跳过重复 | `merging()` 保首次出现顺序 |

接入点只有两个：`ExerciseLibrary.entry(for:merging:)` 和 `ExerciseAliasResolver.match(...)`。**不要在调用点各写一遍映射**，否则漏一处就等于没做。

**护栏测试**（`ExerciseMergeMapTests`，9 条）：表里每条的目标必须在 `ExerciseLibrary.identifiers` 内、`cycles` 必须为空。这两条现在是空真，等表被填上就立刻生效。

**参考材料**：`docs/specs/exercise-pool-crosswalk.md` 记了 GymMane 448 条动作与我们 39 条的对照，以及「能挪什么、不能挪什么」。三条要点：

- 动作名称/肌群/器械/难度是事实性数据，可用；`steps` 英文指导语是 CC BY-SA 表达性内容，**不要照抄**
- 388 张图里 300 张来自我们已有的 bryllim 302，剩 88 张全是器械向——**图示没有增量**
- 448 条**一条中文都没有**，扩库的成本大头是写中文要点，不是拿数据

## 6.28 扩库时最容易漏的不是动作，是「第二份清单」（2026-10-24）

动作库从 39 扩到 43 时挖出来的。**`ExerciseLibrary` 之外还有一处地方在维护动作清单，扩库不跟就会静默失效**：

| 位置 | 漏了会怎样 |
|---|---|
| `PlanCatalog.items` | 本地生成器永远排不到新动作。上一轮 18→39 时漏了，21 条动作对生成器完全不可见，而且**没有任何测试会红** |
| `ExerciseAliasResolver.aliases` | 用户说新动作名认不出，走「猜」的降级路径，校对页标橙 |
| `gen_figures.py` 的 `MAPPING` | 新动作回落 `_generic` 占位图，同样是静默的 |
| `FigureLibraryTests.records.count` | 这个是唯一会红的，但红在「数字不对」，不告诉你**漏了哪个动作** |

`PlanCatalog` 已改成从动作库派生（`purposes` 含 `.strength` 的进池，`isDynamic` 取 `purposes` 含 `.warmup`），核对过原 18 条四个字段能精确复现。别名与图示两处仍是手工，扩库时按下面的顺序走：

1. 动作进 `ExerciseCatalogLower/Upper/Core`（含 `cues` ≥2、`mistakes` ≥1、`regressionName` 非空）
2. 别名补 ≥3 个叫法，**并且自己的名字必须能认出自己**（`ExerciseNounTests.everyEntryHasEnoughAliases` 会查）
3. `gen_figures.py` 加 MAPPING，重跑生成器
4. 门禁数字：`FigureLibraryTests` records = MAPPING 条数 + 1、`ExerciseLibraryTests` dedicated ≥ 同数、SPEC §11

**另一个坑：`regressionId` 不等于「换动作」。** 深蹲降阶到靠墙静蹲，两个都压膝——那是「更轻的做法」。要表达「完全绕开不适部位」用 `alternativeId`（§5.6）。之前 `PlanSafetyChecker` 拿 `regressionId` 判「可换成」，而库里所有降阶目标都命中同样的部位，那条分支恒为空。

**康复类动作要同时满足三条**，缺一条就会出问题：

| 字段 | 值 | 缺了会怎样 |
|---|---|---|
| `affectedParts` | `[]` | 标上部位的话，用户在「哪里不舒服」里选中它，这个动作会被自己的警告标红——而它正是开给用户的 |
| `relievedParts` | 受益部位 | 校对页不会推荐它，「加法」还是没做 |
| `purposes` | `[.mobility]`，**不含 `.strength`** | 会被排进训练主项。`PlanCatalog` 的入选条件就是 `purposes.contains(.strength)` |

`PlanSafetyChecker.reliefs` 里还有一条运行时约束：推荐的动作必须 `affectedParts` 与不适部位不相交，写成了测试 `reliefsDoNotConflictWithItself`。

## 6.29 计划来源、版本号与「今天不练」（2026-10-25）

**`WorkoutPlan.source` 曾经是个死字段。** 它一直在模型里，但自定义 `init(from:)` 硬写成 `.manual`，`CodingKeys` 也没有它——存进 SwiftData 再读出来，AI 生成的计划和手写的一模一样。现在补进编解码，并用 `decodeIfPresent` 兼容老存档（缺字段回落 `.manual`）。**加这类字段前先看 `init(from:)`**，默认的合成实现不一定在用。

五个取值里，`generated` 是这次新加的：本地规则生成的不算「机器写的内容」，不该贴「AI 可能出错」的提示。判定收敛在 `PlanSource.isMachineWritten`，别在各处写 `== .ai`。

**`revision` 是「第几版」，不是「改了几次」。** 首次生成是 1，每调整一次 +1。它同时是重排的随机种子（`PlanGenerator.makePlan(profile:variation:)`）——`variation = 0` 必须与不传时逐字节一致，否则老用户重启 App 会看到计划自己变了，有测试锁住这条。

**「今天不练」不是「跳过一组」。** 它标记的是日程，不是组次：

- 存 `DaySkipStore`（UserDefaults，`yyyy-MM-dd` 键，保留 120 天），不进 `SetLog`
- 本周目标分母减一（`daysPerWeek - skippedThisWeek`），完成率分子不变
- 理由：一整天没练不是「漏了 12 组」。记 12 个跳过会让分母凭空涨一截，把「临时有事」和「做不动」混成一类——而降阶率/跳过率是我们相对 GymMane 唯一的硬差异点，不能弄脏

**三个提示放在三个位置，别合并：**

| 位置 | 内容 | 触发 |
|---|---|---|
| 校对页顶部 | 「AI 可能写错动作名、组数、时长」 | `isMachineWritten` |
| 校对页底部 + 计划日详情 | 医学免责 | 无条件（原来只在填了不适部位时显示，等于多数人看不到） |
| 设置 → 健康提示与免责 | 五条完整说明 | 用户主动点 |

设置里那张卡放在「大字模式」后面，不放「关于」里——放底部等于没人看得到。

## 6.30b 音频会话仲裁：注册要带 owner，借了必须还（2026-10-25）

`AudioSessionArbiter` 是音频会话的唯一所有者，播报与收音都通过它借还（`AudioSessionLease` 引用计数）。三条约束，破坏任意一条都会变成「麦克风橙点不灭 / 播报静默」：

1. **`observeInterruptions(of:_:)` 必须传自己当 owner。** 闭包弱引用的是注册者，owner 释放后这条订阅会被自动剪枝。原来 `listeners` 是 `[() -> Void]` 且只增不减——语音输入每点一次麦克风就新建一个转写器，每个 `init` 往里塞一条永久闭包。
2. **`addObserver` 的 token 必须留住。** block 版注册不会因为 token 释放而自动注销，丢掉 token 等于「永远无法取消观察」，token 对象本身也丢在系统里。deinit 里显式移除。
3. **借了必须还，早退也要还。** 两处曾经漏掉：转写器 `format.sampleRate == 0` 时直接 `throw`（录音租约永久 +1 → 会话常驻 `.record`，之后 `borrow(.playback)` 不再触发激活，播报全哑）；音条渲染器在引擎启动失败时仍借播放租约，而引擎没起来就没有播完回调，租约永远不还。现在都按「先确认能播/能录，再借」或「早退前 release」处理。

## 6.30 会话账本与保持时间进阶（2026-10-25）

**完成率与剂量分账。** 会话里可以加组之后，同一个训练日有两种组：计划内与额外。完成率的分母锁计划组数，额外组不进分母、也不让 `HistoryStats.isCompleted` 成立；额外组只进剂量（本周有效组与肌群分布），带 `SetOrigin.extra`。跳过一组再加两组，仍是 11/12。口径依据见 ADR-0006。

**会话计数只有一个出处。** `SessionLedger` 按 `origin` 分账、按 `(sessionId, prescriptionId, setIndex, origin)` 去重；`SessionRecap` 是它的投影，`WorkoutSession.completedSets/progress/recap` 全部从它取数，`DoseReport` 的 `completedSets` / `skips` 只数计划内。UI 不再自己数 logs。以后改分母先改账本，别在各视图里加 `filter`。

**旧数据兼容有两处，缺一条就会静默丢数据**：`SetLog.init(from:)` 对缺失或未知的 `origin` 都回落 `.prescribed`；`SetLogEntity.originRaw` 是可选列，旧库读出来也是计划内。`WorkoutCheckpointStore.load()` 用 `try?`，解码一抛错整条断点就没了——所以 `origin` 用 `decodeIfPresent(String)` 再 `init(rawValue:)`，不要直接 `decode(SetOrigin.self)`。

**静态动作走保持时间轴。** `ProgressionAxis` 只抽两根：`reps` 与 `holdSeconds`，`distanceM` 没有轴。余力连续两次 ≤ 2 → 保持时间 +5 秒，上限 60 秒；到顶沉默，不转成加组。余力档位对静态映射为 10 / 5 / 2 秒，让「还能撑 10 秒」加 5 秒后仍留半档。强证据仍只覆盖 reps——UI 不记录「多撑了几秒」，`clearedEverySet` 对静态没有可用数据。

**加组已落（2026-10-25 续）**：`WorkoutSession.script` 在 `flow.steps` 上插入 `.set`，checkpoint 直接存整份脚本（`WorkoutCheckpoint.steps`），旧断点回落计划展开；完成额外组 `origin = .extra`，跳过不落日志，一节课最多 3 组。结束页 / 记录页 / 播报补「额外 N 组」，播报用 `finishedWithExtras`，完成率仍按计划组数。

**静态减量轴已落（2026-10-25 续）**：疼 −20% 向下取整到 5 秒（5 秒地板回落到减组），太累 −5 秒（地板沉默），降量 / 停练恢复也走同一根轴（×0.6 / ×0.8，按 5 秒取整），距离动作不变。**没做的**：静态强证据（UI 不记录超时秒数）；休息页按钮与真机旧库迁移待手动走查。

本轮单测 730 条全绿。

## 7. 换机后容易踩的坑
1. **`xcodegen generate` 会改脏 `DongKe.xcodeproj`**：这个目录是入库的（与早期说法相反，`git ls-files` 可查），所以每次生成工程都会在 `project.pbxproj` / `DongKe.xcscheme` 里留 diff。改 `project.yml` 后**必须**重跑生成并一起提交，否则别人拉到的是旧工程。
2. **把历史红当环境问题**：先看 `docs/GATE-2-TEST-REPORT.md` 的红转绿顺序（该报告是 2026-10-22 的历史快照，当前已全绿）。
3. **骨架门禁红被当成回归**：打样期数据只有 2 帧，动态动作欠第 3 帧。判红前先核对 `figure-specs` 数据版本，见 SPEC §11 最后一条。
4. **`git push` 直连 22 端口超时**：本机走代理。本地代理在 `127.0.0.1:7890` 时用
   `git -c core.sshCommand="ssh -o ProxyCommand='nc -X connect -x 127.0.0.1:7890 %h %p'" push origin main`。
   港区/公司网络换端口就换这一段，别去改 remote 地址。

## 6.31 SwiftData 的 #Predicate 会硬崩，单测抓不到（2026-11-02）

个人纪录那一票要给 `SetLogStore` 加「按动作 id 查历史」。第一版这样写：

```swift
#Predicate { entity in
    entity.completedAt < date && ids.contains(entity.catalogId ?? "")
}
```

编译通过、785 条单测全绿，**模拟器一启动就崩**：

```
CoreData: error: unimplemented SQL generation for predicate :
(TERNARY(catalogId != nil, catalogId, "") IN {"squat"}) (bad LHS)
*** Terminating app due to uncaught exception 'NSInvalidArgumentException'
```

三件事要记住：

1. **`?? ""` 会把可选列翻译成 `TERNARY(...)`，CoreData 的 SQL 生成器不认这个 LHS。** 不要在 `#Predicate` 里给可选字段兜默认值。
2. **这是 NSException，不是会返回的 error。** `try? context.fetch` 吞不掉它，进程直接终止。
3. **正确写法是按 id 逐个查再合并**：`entity.catalogId == id`（可选列与常量比较没问题），不要在谓词里遍历数组。

```swift
for id in ids {
    let descriptor = FetchDescriptor<SetLogEntity>(
        predicate: #Predicate { $0.completedAt < date && $0.catalogId == id },
        sortBy: [SortDescriptor(\.completedAt, order: .reverse)]
    )
    result += ((try? context.fetch(descriptor)) ?? []).compactMap(Self.log(from:))
}
```

**这一类 bug 的教训在流程上，不在代码上**：单测只跑 `DongKeCore`，一行 SwiftData 都不碰；「编译过 + 单测绿」证明不了 App 能启动。凡是改到 `DongKe/Data/Persistence` 的票，**必须装到模拟器跑一次那条路**，`xcrun simctl io … screenshot` 截图留证。

### 预览路径上没有 setLogStore

`DK_PREVIEW=workout` 是在 `AppShell.init` 里直接造 `WorkoutSession` 的，那条路**不走 `startWorkout`**，所以 `session.setLogStore` 是 nil（真正的会话才在 `startWorkout` 里挂上）。

视图要从 `@Environment(SetLogStore.self)` 取，不要从 `session.setLogStore` 取——否则真机上看得到、预览里永远是空，「预览对不上真机」这种假 bug 会反复耗时间。

### 验证用的种子

`DK_SEED_RECORDS=1` 会写两条深蹲历史（6 天前 12/11/10、3 天前 10/10/9），用来给训练页那行「上次 10 · 最好 12」截图。它和 `DK_SEED_DEMO` 一起用：

```bash
SIMCTL_CHILD_DK_SEED_DEMO=1 SIMCTL_CHILD_DK_SEED_RECORDS=1 \
SIMCTL_CHILD_DK_PREVIEW=workout \
xcrun simctl launch <UDID> app.dongke.ios
```

## 6.32 加了新 @Model 就等于赌了一次迁移（2026-11-02）

微剂量要一张新表。`MicroDoseEntity` 加进 `ModelContainer(for:)` 的列表之后，全新安装一路正常；**但升级路径没验过**——这一轮全是卸载重装。

真正的风险不在「迁移失败会崩」，在**它会静默降级**：

```swift
do {
    container = try ModelContainer(for: …, configurations: configuration)
} catch {
    container = try! ModelContainer(for: …, configurations: ModelConfiguration(isStoredInMemoryOnly: true))
}
```

迁移抛错时走 `catch`，App 照常启动、界面照常有空计划，**用户的历史记录全在内存里，杀进程就没了**，而且没有任何提示。

所以：**加表 / 加列之后，必须做一次「装旧包 → 产生数据 → 覆盖装新包 → 看数据还在不在」**。本地没有旧包时，至少把它记成上架前的一项检查（同 `docs/RELEASE.md` 的口径）。别拿「全新安装能跑」当迁移验证。

## 6.33 加 App Group 会让 SwiftData 悄悄换库路径（2026-11-24）

给 target 声明 App Group 之后，`ModelConfiguration()` 的默认值 `groupContainer: .automatic` 会把 **`default.store` 搬进共享组**（iOS 26/27 起的行为），App 自己的 `Library/Application Support` 里新建一个空库都不建。

后果不是崩溃，是**用户数据看起来全丢了**：旧库还在 App 容器里，但 App 去共享组读一个空库，档案/计划/记录全空，没有任何报错。实测路径：

```
~/Library/Developer/CoreSimulator/Devices/<UDID>/data/Containers/Shared/AppGroup/<group>/Library/Application Support/default.store
```

修法：显式钉死 App 自己的容器。

```swift
let configuration = ModelConfiguration(groupContainer: .none)
```

验证方式（模拟器）：

```bash
xcrun simctl get_app_container <UDID> app.dongke.ios data
# 期望：<data>/Library/Application Support/default.store 存在
xcrun simctl get_app_container <UDID> app.dongke.ios group.com.dongke.shared
# 期望：只有 workouts/（checkpoint / pending-logs / watch-context），没有 default.store
```

另外，`catch` 里的内存库兜底现在会在 DEBUG 打一行 `ModelContainer failed:` —— 以后排查「数据不见了」先搜这行。

App Group 里的三件东西与本机 SwiftData 的分工见 `docs/specs/IWATCH-APPGROUPS.md`；**不要**让 App Group 存 SwiftData 主库。

## 6.34 Watch 伴生 App 的当前边界（2026-11-24）

**目标**：`DongKeWatch`（watchOS 11），bundle id `app.dongke.ios.watchkitapp`——必须是 iOS app bundle id 的子前缀，否则 `simctl install` 直接拒绝。XcodeGen 会把 Watch app 嵌进 iOS app 的 `Watch/`。

**Core 是同一份源码**：`DongKeCore` 用 `platform: auto` + `supportedDestinations: [iOS, watchOS]`。新增 Core 文件后必须 `xcodegen generate`；框架的 `WATCHOS_DEPLOYMENT_TARGET` 已在 `project.yml` 显式写死，否则会落到 SDK 版本、Watch app 链接不上。

**传输边界**（详见 `docs/specs/IWATCH-APPGROUPS.md`）：

| 方向 | 机制 | 入口 |
|---|---|---|
| iPhone → Watch 上下文 + planRevision | `WCSession.updateApplicationContext` | `DongKe/Services/WatchSyncService.swift` |
| Watch → iPhone 组日志 | `WCSession.transferUserInfo` | `DongKeWatch/WatchLogSender.swift` |
| 每台设备的 outbox / 快照 | App Group `workouts/`（JSONL + flock） | `DongKeCore/Data/AppGroupsStore.swift` |
| iPhone 落库门禁 | outbox → 会话 / `SetLogStore.addIfAbsent` → 清条目 | `DongKe/Services/WatchLogInbox.swift` |
| 版本冲突 | `CheckpointValidator`：notInProgress > planChanged > expired | `DongKeCore/Workout/CheckpointValidator.swift` |

**Watch 侧文件**：`WatchApp.swift`（入口）、`RootView.swift`（路由与 0.25s tick）、`WatchWorkoutView` / `WatchRestView`（训练页与倒计时）、`WatchWorkoutSession`（本地推进 + 日志队列）、`WatchSyncService`（收上下文 + planRevision）。

**两个必须记住的坑**：

1. SwiftData 的 `ModelConfiguration()` 默认 `groupContainer: .automatic`，一加 App Group 就把整库搬走；必须 `.none`（§6.33）。
2. Watch 的本地休息只在上下文 `updatedAt` 变化时被覆盖，否则「+15 秒」会被旧上下文抹掉。
3. **Watch App 的 `LD_RUNPATH_SEARCH_PATHS` 必须显式写 `@executable_path/Frameworks`。**
   project.yml 里不写，Xcode 在这台机器的 watchOS target 上不会补默认值：App 能编、
   `simctl launch` 还返回 PID，但 dyld 找不到 `DongKeCore` 直接崩回表盘。见 §6.36。

**编译验证**：

```bash
xcodegen generate
xcodebuild -project DongKe.xcodeproj -scheme DongKeWatch \
  -destination 'generic/platform=watchOS Simulator' build
xcodebuild -project DongKe.xcodeproj -scheme DongKeWatch \
  -destination 'generic/platform=watchOS' CODE_SIGNING_ALLOWED=NO build
```

**调试钩子**：`DK_WATCH_DEMO_REST=1`（Watch 启动环境变量）直接起 90 秒休息，用于截图/走查。

**未验证**：两端配对后的真实收发、后台定时 flush、W1.2 通知深链。真机前置：开发者后台注册 App Group（Time Sensitive 不阻塞，见 BACKLOG §18）、配对 Apple Watch。任务清单与真机验收项见 `.scratch/iwatch-tickets/PHASE2-PROGRESS.md`；后台逐项操作与报错对照见 `docs/IWATCH-DEVICE-SETUP.md`。

## 6.35 Watch 日志要能自己长出会话（2026-12-05）

**症状**：记录页同一张卡片上，「本周有效组」把 Watch 回传的组算进去了，「训练天 / 连续」不动。

**本质**：`SessionEntity` 只在 `WorkoutSession.persist()`（记一组、结束）时写，
**会话开始那一刻不落账**。所以只要整节的组都在 Watch 上记、iPhone 没进过训练页，
iPhone 侧就只有 `SetLog`、没有会话事实。这不是边缘路径。

**修法**：`SessionRecovery`（`DongKeCore/Workout`）从缓存的 `WatchContext` 反推会话，
`WatchLogInbox` 每次 `drain` 都按「已到的全部日志」重算并 `upsert`。三条别踩：

1. **不要只补一次。** Watch 是**一条一条**发的（`WatchLogSender` 每条一次 `transferUserInfo`），
   iPhone 每收一条 `drain` 一次。用「同批次只补一次」的短路，会话会永久停在第一组，
   `isCompleted` 永假，症状等于没修。
2. **分母不能数 `checkpoint.steps` 里的 `.set`。** `addExtraSet` 会往同一份 `script` 插额外组
   （`setIndex` 大于计划组数），数进去就把额外组算进分母，ADR-0006 从新入口失守。
   现在只数 `setIndex <= 计划组数`（`WatchExerciseInfo.setCount`）的组。
3. **iPhone 要自己留一份上下文。** `WatchSyncService.send` 顺手写 `WatchContextStore`；
   App Group 里的断点在会话结束时就删了，而 Watch 的日志常在结束之后才送达——
   没有这份缓存就还原不出分母。

**走查钩子**（DEBUG）：`DK_SEED_WATCH_LOGS=1|partial|rest` + `DK_PREVIEW=history`。
`partial` 只到 2 组、`rest` 补剩余；会话 id 固定、时间落在昨天，用来验
「同一行从 2/12 推到 12/12、训练天 1/3 → 2/3」。**样本要照对端的发送粒度造**——
一次灌满 outbox 验的是一条不存在的路径。

全量单测 1018 条（`SessionRecoveryTests` 11 条）。

## 6.36 「能编译」不是「能启动」（2026-12-05）

**症状**：`xcodebuild -scheme DongKeWatch build` 成功，`simctl install` 成功，
`simctl launch` 还返回了 PID，但屏幕上还是表盘。

**本质**：主程序 rpath 只有 `@executable_path`，没有 `@executable_path/Frameworks`。
`DongKeCore.framework` 的 install name 是 `@rpath/DongKeCore.framework/DongKeCore`，
dyld 于是去 App 根目录找框架，而它躺在 `App/Frameworks/` 下：

```
dyld: Library not loaded: @rpath/DongKeCore.framework/DongKeCore
```

**规矩**：

1. 加可执行 target 后，第一条命令是 `simctl install` + `simctl launch --console-pty` + 截图，
   不是 `build`。**PID 存在不等于启动成功。**
2. watchOS target 必须在 `project.yml` 里写 `LD_RUNPATH_SEARCH_PATHS`（iOS 侧有默认值，
   会掩盖这个缺口）。
3. 环境前置要现查，别沿文档旧结论：
   `xcrun simctl list runtimes`（有没有 watchOS）、`xcrun simctl list pairs`（配对）、
   `security find-identity -v -p codesigning`（证书）。2026-12-05 时这三项全都齐了，
   而 tickets 里写的还是「本机没有 runtime / 没有证书」。

**当前可用的走查环境**：watchOS 27.2 runtime；`Apple Watch Series 12 (46mm)`
（`EBAB9F31-…`，与 iPhone 18 Pro Max 配对）与 `Series 12 (42mm)`（`CB664EFD-…`）。
手表侧的 `watch-context.json` 可以直接拷进它的 App Group 容器喂给 App
（`simctl get_app_container <watch-udid> app.dongke.ios.watchkitapp group.com.dongke.shared`），
用来单独截某一页，不必等配对发送。

**手表侧单独验某一页的正确做法**：不要手写 `watch-context.json` 塞进容器——
`WCSession` 会保留上一次的 `receivedApplicationContext`，App 一激活就 `apply()` 它，
把手工塞的缓存覆盖掉，看起来像「写了没生效」。要么让 iPhone 端真的进入那个状态再广播
（`DK_PREVIEW=rest` / `DK_PREVIEW=workout`），要么接受验不了。
2026-12-05 用这条路验到：配对收发通、倒计时误差 1 秒、跨进程重启无负数。
见 `docs/IWATCH-PHASE1-VERIFY.md`。

## 6.37 跨设备通道要传「当前活动」，不是「最后一份快照」（2026-12-06）

**症状**：点今日页「三分钟活动一下」，iPhone 正常倒计时，手表毫无反应，
屏幕上还写着「本次训练已过期 / 请在 iPhone 上重新开始」。

**本质**：iPhone → Watch 只有 `WatchContext` 一种载荷，只能被覆盖、不能清空。

1. 微剂量既不是会话也不产生断点，`WatchSyncService.send` 一次都不调用——**不是丢包**。
2. 上一份上下文的终态永久驻留：正常结束是「训练已结束」、跨天是「本次训练已过期」，
   一直画到下一次训练把它覆盖。「请在 iPhone 上开始训练」这个正常待机态，
   只有**从没收到过上下文**的设备才见得到。

**规矩**：

1. 载荷带判别位：`WatchActivity { idle | workout | microDose }`。不要靠「有没有字段」猜，
   否则「没有活动」和「字段解不出」长得一样，最后又退回把旧快照挂着。
2. 时间兜底放在 Core 的纯函数里（`WatchActivityResolver.display`）：跨天 / 已结束 /
   越界 → `idle`；微剂量过 `endAt + 90s` → `idle`。**宽限是必需的**：相位切换有几百
   毫秒空窗，没宽限会每 40 秒闪一下待机页。
3. **微剂量不许进 `WatchContext`，也不许写 `WatchContextStore`。**
   `SessionRecovery` 会拿 `WatchContext` + 日志反推会话，塞进去就造出假会话，
   「训练天」与完成率一起被污染（ADR-0006 失守）。
4. **`idle` 也不许清 `WatchContextStore`。** 那是会话结束后的日志补写凭据：
   Watch 的日志常在结束之后才送达，清掉就再也还原不出会话。
5. 微剂量结束后要能回到**仍在进行**的训练：判据读磁盘上那份上下文，
   不要用内存副本——手机被系统杀掉再打开，内存里早没了。

**验过的路径**（46mm 模拟器）：训练页 → 微剂量镜像（绿环 00:33）→ 组间休息（橙 00:09）
→ 做完自动回训练页；没有训练在跑时，做完回待机；跨天旧快照回落待机。
单测 `WatchActivityTests` 23 条。

**没验**：微剂量镜像在 42mm 上的排版与真机抬腕可读性；「手表在微剂量期间收到训练上下文」
（两种活动同时来的优先级——后到的覆盖先到的，没有队列）。

## 6.38 验通知时，先证「请求存在」，再谈「送达」（2026-12-06）

**症状**：想验「通知到点」，`DK_PREVIEW=rest` 起休息页，等 70 秒，
`DeliveredNotifications.plist` 一直是空的。看起来像系统不投递。

**本质**：空的送达记录有两种完全不同的原因，混在一起会误导：

1. **预览路径压根没排通知。** `AppShell` 的 `init` 采纳预览会话时没接
   `restNotifications`（生产路径在 `start()` / `resumeInto()` 里接），于是
   `syncRestNotification()` 第一行 `guard let restNotifications else { return }` 直接返回。
   已修：预览会话也注入，与生产一致。
2. **前台不投递是设计如此。** App 在前台时系统不把通知放进通知中心，除非 delegate 的
   `willPresent` 返回展示选项。验送达必须先把 App 切后台。

**规矩**：

1. 验送达前先读 `PendingNotifications.plist`，确认那条请求真的在；不在就别看送达。
2. 送达记录位置：`<sim>/data/Library/UserNotifications/<app-uuid>/`
   （`DeliveredNotifications.plist` / `PendingNotifications.plist`），是 `NSKeyedArchiver`，
   用 plistlib 解 `$objects` 里带 `NS.keys`/`NS.objects` 的字典就能拿到
   `InterruptionLevel`（passive=0 / active=1 / timeSensitive=2 / critical=3）等字段。
3. 切后台用 `xcrun simctl launch <device> com.apple.Preferences`，比自己按 Home 可靠。

**2026-12-06 验到**：4 条待发请求 `InterruptionLevel` 全为 2（1 条 `TriggerTimeInterval≈70s`
是休息结束）；切后台 80 秒后送达 1 条 `level 2`。专注模式下的实际穿透仍需真机。

## 6.39 删过手表产物以后，iOS 构建会要 x86_64（2026-12-10）

**症状**：`xcodebuild -scheme DongKe -destination 'platform=iOS Simulator,id=<arm64 机>' build-for-testing`
突然失败在链接 `DongKeWatch`：

```
tapi error: missing required architecture x86_64 in file
.../EagerLinkingTBDs/Debug-watchsimulator/DongKeCore.framework/DongKeCore.tbd
```

代码一行没改，只是之前跑过 `-scheme DongKeWatch -destination 'platform=watchOS Simulator,id=<42mm>'`、
又删过 `Build/Products/Debug-watchsimulator`。

**本质**：Embed Watch Content 在 iOS 构建里对 watch 切片默认按「fat」要 x86_64，
而 `ONLY_ACTIVE_ARCH=YES` 的 Debug 只出了 arm64 的 `DongKeCore.framework`。

**做法**：给 iOS 构建显式 `ARCHS=arm64`。加到本机跑测试的命令里，比修 podspec 式的架构设置省事：

```bash
xcodebuild -project DongKe.xcodeproj -scheme DongKe \
  -destination 'platform=iOS Simulator,id=<UDID>' \
  ARCHS=arm64 OTHER_SWIFT_FLAGS='$(inherited) -Xfrontend -disable-sandbox' build-for-testing
```

## 6.40 计划里的动作名是语言快照，不是「当前语言」（2026-12-10）

**症状**：英文界面里，计划页的「One step down」卡片写着 `深蹲 4 sets → 2 sets`，
训练页动作名也是中文；抬腕播报更直接，`深蹲, set 1 of 4, 12 reps`。

**本质**：动作名在**生成/导入那一刻**就写死进计划（`ExercisePrescription.name`），
之后界面语言变了它不会变。老计划、示例计划都是中文快照。这不是 catalog 能修的东西——
catalog 管的是界面字面量，数据要走语言参数。

**做法**（`PlanLocalization`，`DongKeCore/Localization/`）：

1. 读计划时投影一次：**只在英文界面 + 名字含汉字 + `catalogId` 命中内置库**时换成英文名。
2. `ActivePlanProvider.raw` 是唯一入口，所以计划页 / 今日页 / 训练页 / 剂量建议一次覆盖。
3. 播报 builder 复用同一个函数，屏幕上和耳朵里不会再打架。
4. 中文界面原样返回——导入的英文计划不会被改写成中文名。自定义动作（`user_*`）永远用原名。

**别再做的事**：把 `SessionEntity.title` 也「顺便」迁一遍。历史记录是既成事实，
ADR-0006 要求历史数据永不改写。

## 6.41 描述文件「文件找不到」是构建缓存，不是签名坏了（2026-12-10）

**症状**：真机构建报

```
Build input file cannot be found:
~/Library/Developer/Xcode/UserData/Provisioning Profiles/dfc2f223-….mobileprovision
Did you forget to declare this file as an output of a script phase…
```

去那个目录看，文件确实不在；再看 `project.yml`，签名是 `CODE_SIGN_STYLE: Automatic`，
pbxproj 里也没有任何 `PROVISIONING_PROFILE` 硬编码。

**本质**：Automatic 签名每次刷新都会重签一份 profile，**UUID 会变**。旧的 build description
（`Build/Intermediates.noindex/XCBuildData/…/manifest.json`）里还写着上一份的路径，
Xcode 把它当成「构建输入」，于是报文件缺失。真正在用的那份早就换了名字。

**修法**（不动工程、不动账号）：

```bash
rm -rf ~/Library/Developer/Xcode/DerivedData/DongKe-*/Build/Intermediates.noindex/XCBuildData
rm -f  ~/Library/Developer/Xcode/DerivedData/DongKe-*/Build/Intermediates.noindex/build.db
```

然后重编。命令行 `xcodebuild` 遇到同类问题时，加 `-allowProvisioningUpdates`；
`grep -rl "<那个 UUID>" DerivedData` 能确认缓存里是谁在引用它。

**命令行装真机**：

```bash
xcodebuild -project DongKe.xcodeproj -scheme DongKe \
  -destination 'platform=iOS,id=<设备 UDID>' \
  -derivedDataPath /tmp/dk-device -allowProvisioningUpdates build
xcrun devicectl device install app --device <UDID> /tmp/dk-device/Build/Products/Debug-iphoneos/DongKe.app
xcrun devicectl device process launch --device <UDID> app.dongke.ios   # 锁屏时会报 Locked
```

**查 profile 真实内容**别用 `plutil -extract`（key 含点号会失配，看起来像「没有 App Group」）：

```bash
security cms -D -i "<profile>.mobileprovision" > /tmp/p.plist && plutil -p /tmp/p.plist
```

## 6.42 StoreKit 沙盒假红：重启还不够，要等 daemon（2026-12-10）

**症状**：`DongKeAppTests` 报 `productUnavailable`、`displayPrices` 为空；重启模拟器后**仍然红**。

**本质**：`boot` 返回不等于 StoreKit 的 daemon 就绪。刚 `simctl boot` + `bootstatus`
就立刻 `test-without-building`，商品会查成空。等十几秒再跑同一份测试，8/8 全绿（0.5 秒）。

**做法**：重启模拟器后先别急着跑；第一次红、第二次绿，就按环境问题处理，别改实现。
（§6.31 那条讲的是另一回事：连续 install/launch 后的同一症状，重启能恢复。）

## 6.43 演示数据是语言快照，截图必须「清空 → 按目标语言播种」（2026-12-10）

**症状**：中文界面里计划标题和会话标题是英文（`Lower body strength`）。

**本质**：`demoSeed` 与 `DK_SEED_SESSION` 的标题走 `AppLanguage.text`，写库那一刻的语言
就定死了。之前用英文跑过，存档里就是英文；切中文不会改数据。

**做法**：商品图与截图一律 `simctl uninstall → install → 目标语言启动 → seed`。
配合 `DK_SEED_RECORDS=1`（组日志）与 `DK_SEED_SESSION=1`（会话），记录页三个数才自洽
（只有组日志时会出现「3 有效组 / 0 训练天」的穿帮）。

`DK_PREVIEW=detail` 比 `library` 更适合当「动作库」商品图：图示 + 要点 + 常见错误 + 降阶都在一屏。

## 6.44 手表包没有图标，上传直接被校验拒（2026-12-10）

**症状**：上传 1.2.0 (build 3) 后 App Store Connect 报两条：

```
Missing Info.plist value. A value for the Info.plist key 'CFBundleIconName' is
missing in the bundle 'app.dongke.ios.watchkitapp'.
Missing Icons. No icons found for watch application 'DongKe.app/Watch/DongKeWatch.app'.
Make sure that its Info.plist file includes entries for CFBundleIconFiles.
```

**本质**：`DongKeWatch` **根本没有 asset catalog**。它的图标一直没做，工程里也没有
`ASSETCATALOG_COMPILER_APPICON_NAME`——`GENERATE_INFOPLIST_FILE` 只会生成
`CFBundleIcons` 这类由 actool 供料的结构，没有 catalog 就什么都没有。

**做法**：

1. 新建 `DongKeWatch/Resources/Assets.xcassets/AppIcon.appiconset`，**单尺寸 1024**
   （`idiom: universal` / `platform: watchos`），并设 `ASSETCATALOG_COMPILER_APPICON_NAME: AppIcon`。
   这与 Apple 自家手表 App 同构：`NanoCalculator.app` 的 `Assets.car` 里就是一个 1024 的
   `AppIcon`，Info.plist 也只有嵌套的 `CFBundleIcons → CFBundlePrimaryIcon → CFBundleIconName`，
   **没有顶层 `CFBundleIconName`，也没有 `CFBundleIconFiles`**。校验器报的那两个键是「一个图标都没找到」
   时的通用提示，不是要你去手写。
2. **不能直接拷 iOS 那张 1024**：表盘按圆形遮罩裁，iOS 版把对勾与星角铺到了画布边缘
   （最远半径 520 > 512），会被切掉。`scripts/gen-watch-icon.py` 做三件事：
   用归一化卷积把白图形从渐变底里抹掉、把图形重新居中缩到「最远半径 = 0.80 × 512」、再以白色合成。

**验证**（不看 Xcode UI，直接查产物）：

```bash
plutil -p ".../DongKeWatch.app/Info.plist" | grep -A3 CFBundleIcons   # 有 CFBundlePrimaryIcon → CFBundleIconName
xcrun assetutil --info ".../DongKeWatch.app/Assets.car" | grep -A3 AppIcon
```

归档后再看 `DongKe.app/Watch/DongKeWatch.app` 里同样两份东西——校验器看的是嵌入的那份。

## 6.45 `INFOPLIST_KEY_*` 只认白名单，不认识的静默丢弃（2026-12-10）

想给手表包补顶层 `CFBundleIconName`，试了 `INFOPLIST_KEY_CFBundleIconName: AppIcon`：
构建成功、plist 里没有。再加一个肯定不存在的 `INFOPLIST_KEY_DKProbeKey: hello` 做对照，
同样不出现——所以是白名单机制在丢键，不是这条键名写错。

**结论**：需要生僻 Info.plist 键时，别指望 `INFOPLIST_KEY_`；要么自己维护整份 plist
（关掉 `GENERATE_INFOPLIST_FILE`），要么让工具链生成（actool 供料）。这次属于第二种，不需要手写。
