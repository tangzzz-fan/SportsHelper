# 动刻（DongKe）商业化、双语出海与 ASO 改造方案

> **日期**：2026-12-08 ｜ **分支**：`feat/monetization-global-aso`（基于 `develop@7d9a8c6`）  
> **状态**：§8 的 7 条口径已于 2026-12-09 按推荐值放行（见 §8「拍板记录」），票 01 已落地，票 02 起按此施工  
> **上游依据**：`Re-Init/01-程序员-iOS全栈/07-DongKe-ASO与变现改造方案.md`、`docs/FROZEN-BASELINE.md`、`docs/APPSTORE.md`、`docs/RELEASE.md`、`docs/specs/IWATCH.md`、`docs/adr/0001..0007`  
> **本地票池**：`.scratch/monetization-global-aso/README.md`（`issues/01..09`）

---

## 0. 结论与改造目标

`DongKe` 截至 1.1.0 (build 2) 在产品执行深度上已经远超一般独立健身 App：四级计划导入链（`PlanImportService`）、58 个动作库与 3 帧矢量图、三态打卡与负重记录、剂量回路与减载周、训练回执（`TrainingReceipt`）、以及 `DongKeWatch`（watchOS 11 伴生 App 与 `WatchActivity` 双向同步）全部已有工程落地。

当前真正卡住商业变现的不是缺功能，而是 **4 处面向市场的断点**：

1. **零变现闭环**：全仓无 StoreKit、无付费墙、无 Pro 权益切分，ASC 定价栏仍是「免费，无内购」（`docs/APPSTORE.md` §0）。
2. **仅简体中文 + 中国区 ICP 阻断**：全仓当前 **0 个 `.xcstrings` / `.lproj`**，172 个 Swift 文件含约 1,995 行中文硬编码；而中国区新上架必须有 ICP 备案号（`docs/RELEASE.md` §4），且高付费意愿的 Apple Watch / 健身订阅人群集中在美区与英语区（`en-US`）。
3. **ASO 标题与转化图未对齐真实卖点**：当前名称 `动刻`（2/30 字）几乎无自然搜索权重；商品图仅 5 张中文图，且存在 `3-计划.png` 标签栏遮挡、`05-记录.png` 演示数据缺 `SetLog`（显示本周有效组 0）、描述里动作数滞后（写 50 实际已扩至 58）等硬伤。
4. **上架前阻断项未收口**：隐私政策与支持页未托管、无订阅条款（3.1.2 必查）、`HealthNoticeView` 与 `ai-defaults.json` 口径未统一、App Group / Time Sensitive 真机能力与 ASC 记录未闭环。

### 本轮三条并行目标（目标版本：`1.2.0`）

```
M1 变现闭环（原生 StoreKit 2，零第三方）  ──┐
                                              ├──> M3 上架清障 + 双语 ASO + 商品图重出 ──> 提审 + 30 天冷启动验证
M2 中英双语出海（en-US + zh-Hans 全链路）  ──┘
                                              └──> 副产物：抽离可复用的零依赖 IndieIOSKit 商业底座
```

---

## 1. 上游商业方案 vs 现有代码实盘核对（5 处关键纠偏）

在动手前，将 `Re-Init` 中的商业构想逐条与本仓库真实代码和冻结基线对账，**5 处必须按代码现实修正**：

| # | 上游方案原表述 | 本仓代码实盘核查结果 | 本轮改造裁决 |
| :---: | :--- | :--- | :--- |
| **1** | 接入 `RevenueCat + StoreKit 2` | `FROZEN-BASELINE.md` 决策 2、`ARCHITECTURE.md` §3.7、`AGENTS.md` 严守**零第三方依赖**；全仓 `URLSession` 门禁仅允许 `AIPlanClient.swift`；`DongKe/PrivacyInfo.xcprivacy` 声明零追踪、零标识符 | **严禁引入 RevenueCat**。100% 采用 **Apple 原生 StoreKit 2**（iOS 18+ 完备支持 `Product` / `Transaction.currentEntitlements` / `Transaction.updates` / `AppStore.sync()` / Offer Codes / 本地 `.storekit` 沙盒），同时完整守住零账号、零追踪的隐私卖点 |
| **2** | Pro 卖点含「多套训练课表自由切换」 | `PlanStore.swift` 与 `PlanEntity` 刻意设计为单行文档（`key == "activePlan"`）；`PlanCalendar`、`NotificationService`、`CheckpointValidator`、`WatchSyncService` 全部依赖单一 `activePlan` + `revision` | **本期不改成多计划表**（避免牵动 SwiftData 迁移与 6 个核心模块回归）。把 Pro 权益锚定在**已经做好且高付费价值的能力**上：无限 AI 粘贴/生成、完整 Apple Watch 伴生同步、训练回执与 4 周 AI 回流闭环、减载周自动化 |
| **3** | Pro 卖点含「Apple Health（健康）数据同步」 | `docs/specs/BACKLOG.md` §9 / §10 与 `docs/specs/IWATCH.md` §8 均明确本期不接 HealthKit；`DongKe/PrivacyInfo.xcprivacy` 明确不勾选「健康与健身」 | **本期不接 HealthKit**，避免触发额外的 HealthKit 审核检查（Guideline 5.1.3）与真机回归面，保留至 1.3 版本按真实用户反馈再定 |
| **4** | 估期「Day 4–7 补齐中英双语 `String Catalog`」 | 实测中文硬编码覆盖 **172 个 Swift 文件 / 1,995 行**：`DongKeCore` 90 文件 1,154 行、`DongKe` 70 文件 713 行、`DongKeWatch` 12 文件 128 行。好消息是 `DraftLineScanner+Dose.swift` 与 `ExerciseAliasResolver.swift` **已内置英文剂量与动作别名**；真正的大头在 58 动作库英文文案、`PlanBriefParser`、`WorkoutAnnouncementBuilder` 与三端 UI | 拆为两张独立票（票 05 Core + 动作库英文层、票 06 UI + Watch `String Catalog`）。**英文播报不录自定义 `.wav`**，直接走系统 `AVSpeechSynthesizer`（`en-US`）兜底，严控工期在 7–10 个业余时段内闭环，确保英文系统下 **0 中英混排**（防 2.1/4.0 被拒） |
| **5** | 忽略既有发布阻断项 | `docs/APPSTORE.md` §7 与 `docs/RELEASE.md` §1–§4 存在 5 处未清阻断：未托管隐私/支持页、`ai-defaults.json` 空 Key 与文案冲突、`3-计划.png` 底部遮挡、`05-记录.png` 缺 `SetLog`、动作数口径写 50（实际 58） | 专设票 07 + 票 08 一次性清零，并在 `privacy.html` / `support.html` 中补齐英文版与自动续费订阅披露条款 |

---

## 2. 变现模型与免费 / Pro 权益切分

### 2.1 四条不可违背的产品红线（对齐现有 ADR）

1. **守住 ADR-0001（不用 AI 也要能开始）**：5 屏引导、本地规则生成周计划（`PlanGenerator`）、iPhone 端完整逐组跟练、组间倒计时、三态打卡（含「这组做不动」降阶）、58 动作库与 3 帧矢量图、基础提醒、数据清空——**永久免费、不设墙**，防止审核按 3.1.1 / 4.2 判「空壳付费墙」。
2. **守住 ADR-0003 / 0004（计划只因用户选择而变）**：付费墙只在用户**主动触发高价值动作**时出现，不在训练中途打断用户（绝不在组间休息或做动作时弹付费墙）。
3. **守住 ADR-0006（完成率与剂量分账）**：免费/Pro 状态不改变任何账本统计口径，历史数据永不锁定、用户降级后仍可查看全部既有记录。
4. **先尝到魔法再收费**：粘贴 AI 文本导入与 Apple Watch 腕上同步均提供真实免费体验额度，让用户亲眼看到「一大段 AI 文本 3 秒变课表 + 抬腕跟练」的魔法瞬间后再自然触发升级。

### 2.2 免费版 vs DongKe Pro 权益矩阵

| 能力模块 | 对应代码入口 | 免费版 | DongKe Pro | 触发付费墙时机 |
| :--- | :--- | :--- | :--- | :--- |
| **引导 + 本地规则排课** | `OnboardingView` / `PlanGenerator` / `PlanAdjustView` | 永久不限 | 永久不限 | 不弹 |
| **iPhone 逐组跟练 / 降阶 / 语音播报 / 58 动作库** | `WorkoutView` / `RestSheetView` / `ExerciseLibraryView` | 永久不限 | 永久不限 | 不弹 |
| **AI 文本 / JSON 粘贴导入 & AI 直连生成** | `ImportView` / `QuickAIPlanSheet` / `PlanView` | **累计免费保存 2 次**（足以完整跑通 2 周体验） | **无限次**粘贴解析与 AI 生成 | 第 3 次点击「识别 / 下一步：确认理解」前弹出 `PaywallSheet`（已保存的当前计划永远可练） |
| **Apple Watch 腕上跟练与双向日志同步** | `WatchSyncService` / `WatchRootView` | **免费体验 3 次会话同步**（`WatchActivity.workout`） | **无限次**腕上跟练、休息环倒计时、微剂量同步与离线日志回传 | 第 4 次训练启动时，iPhone 正常开练、设置页与今日页提示「Watch 同步体验已用完，升级 Pro 解锁」；Watch 端显示温和解锁提示态（不报错、不崩溃） |
| **训练回执（给 ChatGPT 复盘）& 带 4 周记录回流 AI** | `ReceiptSheet` / `AIGenerateCard.receiptToggle` | 可预览训练回执（前 1 次免费复制） | **无限次复制回执 + 一键带 4 周记录直连 AI 调优** | 第 2 次复制回执或勾选「带上最近 4 周记录」时弹出 `PaywallSheet` |
| **周期自动化（每 4 周减载周）** | `SettingsSheet.deloadCard` / `DeloadStore` | 默认关闭，可查看说明 | 一键开启每 4 周自动减载周 | 免费用户打开开关时弹出 `PaywallSheet` |

> **关键设计**：上述 4 项 Pro 能力**全部是代码里已经做完的真实深度功能**，本轮无需开发新业务功能即可形成极强的高价值订阅包。

### 2.3 商品 SKU 与定价策略（StoreKit 2）

建议在 App Store Connect 中建立单一订阅组 `dongke.pro` + 一个非消耗型买断商品：

| 档位 | Product ID（建议） | 类型 | 美区参考价（USD） | 国区参考价（RMB） | 试错策略 |
| :--- | :--- | :--- | :---: | :---: | :--- |
| **年度会员（主推）** | `app.dongke.pro.yearly` | Auto-Renewable Subscription (1 Year) | **\$29.99 / 年**（含 14 天免费试用 Introductory Offer） | **¥68 / 年**（含 14 天免费试用） | 默认高亮选中；换算仅 \$2.50/月，锚定最高 LTV |
| **月度会员（锚点）** | `app.dongke.pro.monthly` | Auto-Renewable Subscription (1 Month) | **\$4.99 / 月** | **¥12 / 月** | 用于衬托年订性价比（省 50%） |
| **终身早鸟买断** | `app.dongke.pro.lifetime` | Non-Consumable | **\$49.99**（上线首季早鸟价） | **¥98** | 承接 Reddit `r/iosapps` / `r/AppleWatchFitness` 痛恨订阅的高付费用户 |

- **小企业计划（App Store Small Business Program）**：上架前务必在 ASC 申请 15% 抽成（年收入 < \$100 万），直接提升 15% 净毛利。
- **冷启动赠码机制**：直接在 ASC 为 `app.dongke.pro.yearly`（1 个月/1 年免费 Offer Code）或 `app.dongke.pro.lifetime`（Promo Codes，每版本最多 100 个）生成兑换码，用于 Reddit / 小红书首批种子用户换真实反馈与五星评分，零额外开发成本（付费墙底部挂系统 `offerCodeRedemption(isPresented:)` 入口即可）。

---

## 3. 技术架构与 Seam 设计（严格遵循本仓分层与零依赖门禁）

### 3.1 模块分布与依赖边界

遵循 `ARCHITECTURE.md` §4.1 与 `AGENTS.md` §5（Seam 落在 `DongKeCore` 公开类型上，`DongKeCoreTests` 纯内存全覆盖）：

```
DongKeCore/Monetization/              # 纯 Foundation + Observation，零 StoreKit / SwiftUI 依赖，100% 单测覆盖
├── ProTier.swift                     # enum ProTier: free | pro(source: subscription | lifetime)
├── ProFeature.swift                  # enum ProFeature: unlimitedImport | watchSync | trainingReceipt | autoDeload
├── FreeQuotaPolicy.swift             # 纯函数配额判定：FreeUsageSnapshot + ProFeature + ProTier → GateDecision(.allowed(remainingFree:) | .requiresPro(ProFeature))
├── ProProductID.swift                # 商品 ID 常量、方案展示排序、年订折扣计算（纯函数）
├── EntitlementEvaluator.swift        # 交易快照 → ProTier（到期、撤销、终身优先），可注入 now
├── FreeQuotaLedger.swift             # 免费额度账本：三个计数 + 最近十节会话去重，Codable
└── PaywallCopy.swift                 # 付费墙利益点与门禁说明的结构化描述符（便于双语与单测验证；随票 03 落地）

DongKeCore/Ports/
└── EntitlementProviding.swift        # @MainActor 协议：tier / availablePlans / purchase(_:) / restore()（供业务层与测试注入 stub）

DongKe/Services/
├── StoreKitService.swift             # @MainActor @Observable，唯一 import StoreKit 的服务；管理 Product 加载、Transaction.updates、currentEntitlements、AppStore.sync()
└── FreeUsageStore.swift              # 持久化本地免费体验次数（Keychain + UserDefaults 双写策略见 §3.3）

DongKe/Features/Paywall/
├── PaywallSheet.swift                # Apple 原生玻璃风格付费墙（严禁紫→粉渐变、严禁 emoji、使用 Theme / Typography / Icons）
└── PaywallSheet+Plans.swift          # 商品卡片、价格标签、恢复购买、兑换码与 3.1.2 法律声明区（控单文件 ≤ 500 行）

DongKe/Resources/
└── DongKe.storekit                   # Xcode StoreKit Configuration File（本地零网络沙盒测试用，入库）
```

### 3.2 关键 Seam 契约（供票 01 TDD 先红后绿）

```swift
public enum ProFeature: String, CaseIterable, Sendable {
    case unlimitedImport
    case watchSync
    case trainingReceipt
    case autoDeload
}

public struct FreeUsageSnapshot: Equatable, Sendable {
    public var importCount: Int
    public var watchSyncCount: Int
    public var receiptCopyCount: Int
}

public enum GateDecision: Equatable, Sendable {
    case allowed(remainingFree: Int?)
    case requiresPro(ProFeature)
}

public enum FreeQuotaPolicy {
    public static let maxFreeImports = 2
    public static let maxFreeWatchSyncs = 3
    public static let maxFreeReceiptCopies = 1

    public static func evaluate(
        feature: ProFeature,
        tier: ProTier,
        usage: FreeUsageSnapshot
    ) -> GateDecision
}
```

- **单测必覆不变量（`DongKeCoreTests/MonetizationTests.swift`）**：
  1. `tier == .pro` 时，无论 `usage` 多大，所有 `ProFeature` 恒返回 `.allowed(remainingFree: nil)`；
  2. `tier == .free` 时，第 1、2 次导入返回 `.allowed(remainingFree: 2 / 1)`，第 3 次（`importCount >= 2`）返回 `.requiresPro(.unlimitedImport)`；
  3. Watch 同步同理：前 3 次放行，第 4 次返回 `.requiresPro(.watchSync)`；
  4. `autoDeload` 对 `.free` 始终返回 `.requiresPro(.autoDeload)`；
  5. 免费用户**导入失败或取消校对不扣额度**——仅在 `PlanReviewView` 点击保存成功且 `plan.source` 属于 `.ai / .pasteJSON / .pasteText` 时 `importCount += 1`；
  6. 免费用户**已激活的本地规则计划与既有历史记录永不拦截**。

### 3.3 防绕过、数据清空与 Watch 联动细节

1. **关于 `DataResetService.clearAll` 的边界**：
   - `StoreKit 2` 的已购权益由 Apple 系统凭证（`Transaction.currentEntitlements`）维护，**绝不受「清空全部数据」影响**（清空后用户仍自动保持 Pro）。
   - 免费体验计数（`FreeUsageStore`）默认存 Keychain（键前缀 `dongke.quota.*`，**不放在 `dk.` UserDefaults 前缀下，也不随 `DataResetService` 清除**），避免用户靠点「清空全部数据」无限刷免费导入额度；同时提供 `#if DEBUG` 环境变量 `DK_RESET_QUOTA=1`、`DK_FORCE_PRO=1`、`DK_FORCE_FREE=1` 方便模拟器调试与截图。
2. **关于 `WatchSyncService` 联动**：
   - 保持 `WatchActivity` 契约极简：新增或复用状态表达「需在 iPhone 解锁 Pro」（例如 `WatchActivity.proRequired` 或由 `WatchSyncService` 在 `GateDecision == .requiresPro(.watchSync)` 时发送 `.proRequired`，`WatchRootView` 展示单屏柔和引导「在 iPhone 上的动刻升级 Pro，继续腕上跟练」——**Watch 端本身不发起支付**，避免 watchOS 支付审核复杂度）。
   - **安全保护**：如果用户正在进行一节已经开启的 Watch 训练，中途绝不掐断；额度仅在新会话开始推送 `WatchContext` 时校验且每个 `sessionId` 只计一次（同一次会话中途重连/多次更新不重复扣次数！）。
3. **关于 `LocalCounters` 本地漏斗观测（零第三方埋点）**：
   - 复用现有 `DongKeCore/Workout/LocalCounters.swift`，新增 4 个纯本地计数器：`paywallShown`、`paywallDismissed`、`purchaseSucceeded`、`restoreTapped`，开发者可在设置页「本机记录」核对链路是否正常触发，继续维持 `PrivacyInfo.xcprivacy` 零 Analytics 声明。
4. **关于 App Store Guideline 3.1.2 必过条款**：
   - `PaywallSheet` 必须清晰呈现：每档**明确价格 + 计费周期**（动态读取 `Product.displayPrice`，严禁写死货币符号）、免费试用转自动续费说明、自动续费取消方式、**「恢复购买」按钮**、以及指向已托管网页的 **隐私政策与使用条款（Apple 标准 EULA 或自托管 Terms）链接**。
   - `SettingsSheet` 顶部新增一张 `ProCard`：未购时展示权益入口 + 「恢复购买」；已购时展示「DongKe Pro 已生效」+ 订阅管理跳转（`AppStore.showManageSubscriptions(in:)`）。

---

## 4. 中英双语国际化架构（`en-US` + `zh-Hans`）

### 4.1 现状量化（实盘扫描结果）

| Target | 含中文文件数 / 总文件数 | 中文行数 | 主要集中区域 |
| :--- | :---: | :---: | :--- |
| `DongKeCore` | 90 / 121 | 1,154 | `ExerciseCatalog{Lower,Upper,Core}.swift`（232 行）、`ExerciseAliasResolver.swift`（84 行）、`PlanBriefParser.swift`（63 行）、`SessionLaunch` / `VoiceClipBank` / `DoseAdjustment` / `TrainingReceipt` / `WorkoutAnnouncement` |
| `DongKe` | 70 / 96 | 713 | `SettingsSheet`、`WorkoutView`、`AppShell`、`HistoryView`、`PlanReviewView`、`RestSheetView`、`OnboardingView`、`ImportView` |
| `DongKeWatch` | 12 / 13 | 128 | `RootView`、`WatchResumeChoiceView`、`WatchRestView`、`WatchWorkoutSession`、`WatchMicroDoseView` |
| **合计** | **172 / 230** | **1,995** | 当前无 `.xcstrings`、无 `.lproj`，`project.yml` 权限说明与 `CFBundleDisplayName` 均为中文硬编码 |

### 4.2 分层本地化策略（避免返工与中英混排）

为保证 **100% 英文系统无中文泄漏** 且 **不破坏现有全部单测**，按 5 层拆解：

1. **应用层 & Watch 层 UI 文案（`Localizable.xcstrings`）**：
   - 为 `DongKe` 与 `DongKeWatch` 启用 Xcode String Catalog（`Localizable.xcstrings`，开发语言 `en` 或 `zh-Hans`，双语键全覆盖 `zh-Hans` + `en`）。
   - `project.yml` 中 `INFOPLIST_KEY_CFBundleDisplayName`、`NSMicrophoneUsageDescription`、`NSSpeechRecognitionUsageDescription` 改由 `InfoPlist.xcstrings` 提供双语：`zh-Hans` 为 `动刻`，`en` 为 `DongKe`。
2. **`DongKeCore` 本地化策略（保持纯 Foundation，不依赖 SwiftUI）**：
   - 在 `DongKeCore` 新增 `Bundle.dongKeCore` 定位器（`Bundle(for: CoreBundleToken.self)`）与轻量 `L10n` 辅助函数，通过 `String(localized:bundle:)` 读取 `DongKeCore/Resources/Localizable.xcstrings`。
   - **测试兼容性护栏**：`DongKeCoreTests` 存在大量断言中文文案的单测（如 `WorkoutAnnouncementTests`、`SessionNarrativeTests`、`TrainingReceiptTests`、`PlanImportService` 错误消息）。设计上**提供 `AppLocale` / 显式 `locale: Locale` 参数（默认 `.current`，或测试桩注入 `zh-Hans` / `en`）**，确保既有全部中文单测零破坏，并新增英文路径关键单测！
3. **58 个内置动作库（`ExerciseCatalog*.swift`）英文覆盖层**：
   - 不改 `ExerciseEntry.id`（全为英文 `snake_case`，天然国际化！）。
   - 保持 `ExerciseLibrary.all` 结构不动，新增 `ExerciseCatalogEN.swift`（按 `id` 映射 `name` / `cues` / `mistakes` / `regressionName` 的地道英文健美运动表达），`ExerciseEntry` 提供 `localizedName(for:)` / `localizedCues(for:)` 等纯函数；`DongKeCoreTests` 加断言校验 **58 条 `id` 英文映射 100% 覆盖、无空串**。
   - 关键修正：`PlanImportService.renamed(_:)` 目前把识别出的动作名强行覆写成中文 `entry.name`（见 `PlanImportService.swift:30`）；需改为按当前展示语言或保留英文名，否则英文用户输入 `Squat 4x12` 会被改写成 `深蹲`！
4. **英文粘贴解析 & 一句话 AI 生成**：
   - **粘贴解析（惊喜现成能力）**：`DraftLineScanner+Dose.swift` 已支持 `sets / reps / sec / min / rest / per side / rounds / km`，`ExerciseAliasResolver.swift` 已覆盖 58 个动作英文名。本轮重点补充 `DraftLineScanner+Text.swift` 的常见英文 ChatGPT 输出格式单测（如 `Day 1 - Upper Body`、`Mon/Wed/Fri`、`- Push-ups: 3 sets of 12 reps (60s rest)`、`Superset`、`Markdown table`），修补实测中漏掉的英文正则边界。
   - **AI 提示词与回执**：`AIPromptBuilder` 与 `TrainingReceiptBuilder` 支持按 `Locale` 切换中/英提示词与回执输出，让美区用户把回执粘回英文 ChatGPT 时全文是地道英文。
   - **`PlanBriefParser`（一句话生成）**：英文环境下补充核心英文关键词规则（frequency `3x/week`、`Mon Wed Fri`、duration `30 min`、equipment `dumbbells / bodyweight / band`、avoid `knee / lower back / shoulder`），未命中词仍回落到确认页可编辑字段，不阻塞流程。
5. **英文训练语音播报（ADR-0007 低成本落地）**：
   - 中文继续沿用现有音条/中文音色链路；
   - 英文环境（`locale.language.languageCode == .english`）不录制离线 `.wav`，由 `WorkoutAnnouncementBuilder` 输出 ≤ 8 词的简短英文口令（如 `"Squats, set 1 of 4, 12 reps"`, `"Rest 60 seconds"`, `"3, 2, 1"`），直接交给 `SystemSpeechRenderer` 选用系统高音质 `en-US` 音色（`AVSpeechSynthesisVoice` Enhanced/Premium 优先）播报，零包体积增加！

---

## 5. App Store ASO 元数据、商品图与提审清障

> 本节确认拍板后，将同步回写并替代 `docs/APPSTORE.md` 对应章节（保持 `docs/APPSTORE.md` 作为 ASC 唯一填写源）。

### 5.1 双语 ASO 元数据（严格字数与合规校验）

- **合规铁律**：标题/副标题/关键词/截图**严禁出现 `iWatch`**（统一写 `Apple Watch` / `Watch` / `手表`）；关键词栏**不放 `ChatGPT` / `Claude` / `DeepSeek` 等第三方商标词**（防 Guideline 4.1 退回），仅在描述与截图中以「AI 写的计划 / AI workout text」场景化表述。

#### 美区 / 全球英语（`en-US` — 核心高客单金矿）

| 字段 | 推荐内容 | 长度校验 | 说明 |
| :--- | :--- | :---: | :--- |
| **App Name** | `DongKe: AI Workout Plan Timer` | **29 / 30** | 精准命中 `AI`、`Workout`、`Plan`、`Timer` 四大美区高流量核心词 |
| **Subtitle** | `Text to Routine & Watch Sync` | **28 / 30** | 1 秒传达「粘贴 AI 文本变课表 + Apple Watch 同步」核心差异化 |
| **Keywords** | `fitness,home,gym,hiit,strength,dumbbell,fat,loss,sets,reps,rest,log,tracker,import,interval,daily` | **97 / 100** | 零空格、无重复词，与标题交叉覆盖 `home workout`、`rest timer`、`fat loss`、`import workout`、`watch tracker` |
| **Promotional Text** | `Paste any AI workout plan into an instant daily routine. Guided set-by-set on iPhone & Apple Watch—no account, 100% private on device.` | **134 / 170** | 可随时热更新，主打「Paste AI plan + Watch + 100% private」 |

#### 中国区 / 简体中文（`zh-Hans`）

| 字段 | 推荐内容 | 长度校验 | 说明 |
| :--- | :--- | :---: | :--- |
| **App 名称** | `动刻 - AI运动计划与居家健身计时` | **18 / 30** | 保留「动刻」品牌 + 补齐「AI」「运动计划」「居家健身」「计时」搜索词（注：原 2 字名称 `动刻` 几乎零自然搜索量） |
| **副标题** | `AI文案一键变课表，支持手表跟练` | **16 / 30** | 直击「粘贴 AI 文案变可执行日程 + 手表抬腕跟练」 |
| **关键词** | `减脂,力量训练,哑铃,自重,无器械,组数,打卡,动作库,运动记录,私教,跟练,断点续练,间歇计时,HIIT,健身课表,燃脂,自律,增肌,拉伸,热身` | **73 / 100** | 剔除标题副标题已覆盖词，补入「间歇计时 / HIIT / 健身课表 / 燃脂 / 自律」 |

> **重要同步项**：商店描述中的动作数量统一从 `50` 更新为 **`58`**（与当前 `ExerciseLibrary.all.count == 58` 一致）；并明确标注「免费包含本地计划与完整 iPhone 逐组训练，升级 Pro 解锁无限 AI 导入、Apple Watch 同步与训练回执」。

### 5.2 商品图改造方案（升级 `.scratch/appstore/tools/compose.py`）

先修两处已知真实缺陷，再生成 **`zh-Hans` + `en-US` 双语各 5 张**（必需档 `1206×2622` + 大屏档 `1320×2868`，严格 RGB 无 alpha）：

1. **先修既有缺陷**：
   - 修复 `PlanView` 底部 `TabIsland` 压住 AI 输入框及按钮的布局问题（`3-计划.png` 此前因此无法上架）；
   - 给 `DK_SEED_SESSION=1` 补全对应 `SetLogEntity` 演示数据，解决 `05-记录.png` 顶部显示「本周有效组 0」的穿帮问题；
   - 新增 Watch 伴生界面实拍/模拟器合成图（或 iPhone + Watch 同框展示），把最高付费转化卖点放到 **第 2 张首屏图**！
2. **新 5 张高转化截图叙事顺序（痛点钩子优先）**：

| 序号 | 中文大字标题 / 副标题 | 英文大字标题 / 副标题 | 展示画面 |
| :---: | :--- | :--- | :--- |
| **01** | **AI 写的计划 / 3 秒变今日课表**<br>粘贴任意文本或 JSON，自动拆解组次与休息 | **Paste Any AI Plan / Instant Daily Routine**<br>Turn text or JSON into guided sets & rest | 粘贴文本 → 校对页 / 今日课表对比 |
| **02** | **抬腕就能练 / Apple Watch 同步**<br>不用掏手机，腕上看组次与休息倒计时环 | **Train Hands-Free / on Apple Watch**<br>Check sets, tap done, rest timer on your wrist | `DongKeWatch` 环形倒计时 + 训练页 |
| **03** | **练的时候不用记 / 逐组语音引导**<br>做不动只降这一组，不算失败 | **Guided Set by Set / Never Lose Count**<br>Voice cues, auto rest timer & guilt-free scaling | `WorkoutView` + 动作矢量图 + 要领 |
| **04** | **58 个动作 / 带图示与护膝替代**<br>伤病部位自动标出，给出更轻动作 | **58 Home Exercises / With Safe Swaps**<br>Clear illustrations, cues & injury-safe options | `ExerciseLibraryView` / 动作详情图 |
| **05** | **练完给 AI 回执 / 数据只留本机**<br>四周真实重量与完成率，一键回流改计划 | **Close the AI Loop / 100% On-Device**<br>Export 4-week receipts · No account · No tracking | `HistoryView`（修复有效组）+ 回执卡 |

### 5.3 上架前必须清零的 6 项阻断（接续 `docs/APPSTORE.md` §7）

1. **内置 Key 口径拍板与清理**：若确认走纯 BYOK（`ai-defaults.json` 保持空 `apiKey`），彻底消除密钥泄露被刷风险，并同步修改 `docs/APPSTORE.md` §2.3 & §5 审核备注；若仍需开箱即用 AI，则改由后续轻量代理或明确设 DeepSeek 极低额度上限。**本方案强烈推荐：1.2.0 走纯 BYOK + 粘贴导入为主卖点**（完全零服务器、零 API 烧钱风险，且更契合欧美隐私卖点；`HealthNoticeView.swift:39` 与代码 100% 一致，无需额外改安全假设）。
2. **静态托管中英双语 `privacy.html` / `support.html` / `terms.html`**：替换占位主体与联系邮箱，补充自动续费订阅管理说明与退订方式（推荐直接用 Cloudflare Pages 或 GitHub Pages 免费托管，零成本）。
3. **更新 `docs/APPSTORE.md` §3 & §4**：年龄分级问卷「App 内购买」改为 **是**；App 隐私问卷确认仍为仅「其他用户内容（仅当用户触发 AI 直连时）」，无追踪、无标识符。
4. **开发者后台能力注册**：在 Apple Developer 后台为 `app.dongke.ios` 注册 App Group `group.com.dongke.shared`、Time Sensitive Notifications、In-App Purchase；为 `app.dongke.ios.watchkitapp` 注册同一 App Group。
5. **海外区先行策略（绕开 ICP 阻塞）**：若个人 ICP 备案尚未办妥，**先勾除中国大陆店面、立刻上架美/日/欧/港澳台等 174 个国家和地区**，同步启动个人 ICP 备案流程，批下来后再一键勾选中国区，绝不因等备案卡死首发验证！
6. **TestFlight 真机闭环验收**：重点验证 Sandbox 购买/恢复购买/续期过期回落、iPhone + 实体 Apple Watch 同步、中英系统语言切换、1.1.0 → 1.2.0 覆盖安装 SwiftData 迁移。

---

## 6. 工程门禁与架构约束核对表

本分支所有后续代码提交必须严格通过现有门禁（`ARCHITECTURE.md` §4.3、`FROZEN-BASELINE.md` §3、`AGENTS.md`）：

- [ ] **零第三方依赖**：无 `Package.resolved` 外部包、无 CocoaPods、无 RevenueCat / Firebase / 统计 SDK。
- [ ] **分层纯洁性**：`DongKeCore/Monetization/` 只 import `Foundation`（及必要时 `Observation`），不 import `StoreKit` / `SwiftUI` / `SwiftData`。
- [ ] **单文件行数**：新增与修改的所有 Swift 文件（含 `DongKeWatch/`）不含空行均 **≤ 500 行**。
- [ ] **零硬编码视觉与图标**：付费墙全部走 `Theme` / `Typography` / `Icons` / `GlassSurface`，0 字面量 `Image(systemName: "...")`、0 十六进制色值、0 emoji、0 紫→粉渐变。
- [ ] **零网络越界**：`URLSession` 仍只出现在 `DongKeCore/AI/AITransport.swift` / `DongKe/Services/AIPlanClient.swift`（StoreKit 2 走 Apple 系统框架，不新增 `URLSession`）。
- [ ] **单测门禁**：`xcodegen generate` 后跑 `DongKeCoreTests` 全绿（按 `AGENTS.md` §1 带 `-Xfrontend -disable-sandbox`），且 `DongKeWatch` generic watchOS 编译通过。
- [ ] **代码注释门禁**：严格按仓库现有风格控制生产代码注释，解释写入 spec 与测试名。

---

## 7. 排期、里程碑与 `IndieIOSKit` 资产沉淀

按朝九晚六每周 18–22 小时（早起 1h + 晚间 1.5h + 周末 8h）拆解为 **3 个可独立验收的里程碑**：

| 里程碑 | 对应票号 | 目标周期 | 里程碑验收产出 |
| :--- | :--- | :---: | :--- |
| **M1｜StoreKit 2 变现闭环** | 票 01 → 02 → 03 → 04 | **Day 1–5**（约 12–15h） | Core 权益策略单测全绿 + `.storekit` 本地沙盒跑通年订/月订/买断/恢复购买 + 4 处业务门禁接线完毕 |
| **M2｜中英双语全链路出海** | 票 05 → 06 | **Day 6–11**（约 16–20h） | 58 动作库英文覆盖 + 英文粘贴/回执/TTS 播报 + iOS & Watch `String Catalog` 完成，英文模拟器全流程 0 中文泄漏 |
| **M3｜清障、双语 ASO 与提审冷启动** | 票 07 → 08 → 09 | **Day 12–14**（约 8–10h） | 修复已知 UI/截图问题、出双语 5 张商店图、托管双语隐私/条款页、TestFlight 真机验、提交 1.2.0 审核；同步启动 Reddit + 小红书冷启动与 30 天止损观察 |

### 副产物沉淀：`IndieIOSKit` 商业底座（服务后续 AI 摄影构图 App & 潜在套件变现）

本轮有意把以下 4 个模块写成**无 DongKe 业务硬耦合**的结构，1.2.0 过审后只需 2 小时即可抽离为独立可复用 Swift Package / 模板仓库 `IndieIOSKit`：
1. `StoreKitService`（Swift 6 严格并发安全、支持订阅 + 买断 + Offer Code + Restore + Debug 覆写）；
2. `PaywallSheet`（Apple 原生 Liquid Glass / iOS 18 回退双路径高转化付费墙模板，自带 3.1.2 合规底栏）；
3. `FreeQuotaPolicy` + `FreeUsageStore`（可单测的“先体验魔法再付费”免费配额引擎 + Keychain 防清空重置）；
4. `.scratch/appstore/tools/compose.py` 双语自动化商品图脚本（改文案即可 10 秒生成符合 2026 Apple 分档的 `1206×2622` / `1320×2868` RGB 商品图）。

---

## 8. 待拍板口径（未决清单 — 拍板前不写业务代码）

按 `AGENTS.md` §5，以下 **7 个关键决策**请逐项确认（每项已给出推荐方案，直接回复「全按推荐」或逐条微调即可开票写代码）：

1. **D1｜首发地区与 ICP 策略**：你目前是否已有个人 ICP 备案号？
   - **推荐**：若暂无 ICP，**1.2.0 先上美/日/欧/港澳台等 174 个海外地区（立刻跑通美金闭环）**，同步办个人 ICP，过审后再勾选中国大陆；不要为等备案卡住发版。
2. **D2｜发布节奏（M1 与 M2 是否合并发 1.2.0）**：
   - **推荐**：若走海外首发，**M1（StoreKit 2）+ M2（中英双语）合并发 1.2.0**（14 天内）；若你已有 ICP 且想先在国区小步测付费，可先用 5 天发 **1.2.0（仅中文 + StoreKit 2）**，再用 7 天发 **1.3.0（中英双语出海）**。
3. **D3｜定价档位与免费体验配额**：
   - **推荐**：美区 **\$29.99/年（14 天试用）｜\$4.99/月｜\$49.99 终身买断**；国区 **¥68/年（14 天试用）｜¥12/月｜¥98 终身买断**。免费额度：**2 次 AI/文本粘贴保存 + 3 次 Apple Watch 会话同步 + 1 次训练回执复制**（本地排课与 iPhone 完整跟练永久免费）。
4. **D4｜内置 DeepSeek API Key 策略（承接 `docs/RELEASE.md` §1.1）**：
   - **推荐**：**1.2.0 保持 `ai-defaults.json` 空 Key（纯 BYOK + 粘贴任意 AI 文案为主路径）**。零 API 烧钱风险、零密钥泄露风险、审核最省心；并同步删掉 `APPSTORE.md` 中「已内置 DeepSeek」的表述。
5. **D5｜Apple Watch 同步的 Pro 门禁交互**：
   - **推荐**：免费体验 3 次会话同步后，第 4 次在 Watch 上展示温和的「升级 DongKe Pro 继续腕上跟练」提示页，iPhone 端正常开练不受阻断；Watch 端本身不接支付界面。
6. **D6｜隐私政策与支持页托管域名 & 联系邮箱**：
   - **推荐**：用 Cloudflare Pages 或 GitHub Pages 免费托管 `docs/appstore/`（补齐 `en` 版与订阅条款页）；需你提供最终对外展示的**联系邮箱**与**版权主体名**（个人英文拼音或品牌名）。
7. **D7｜App 名称（中国区）是否从 `动刻` 扩展为含 ASO 词的名称**：
   - **推荐**：应用桌面图标名（`CFBundleDisplayName`）保持短小精悍的 **`动刻` / `DongKe`**，App Store 商店名称改为 **`动刻 - AI运动计划与居家健身计时`** / **`DongKe: AI Workout Plan Timer`**，兼顾品牌质感与自然搜索流量。

### 拍板记录（2026-12-09）

Tango 指令「开始做 1.2.0 的票」，按 §8 **七条推荐值**放行，不再逐条确认：

| 决策 | 生效口径 | 落地位置 |
| :--- | :--- | :--- |
| D1 | 先上 174 个海外区，中国区等 ICP 备案获批后再勾选 | 票 08（人） |
| D2 | 1.1.0 折进 1.2.0，一次发版；M1 + M2 合并 | 票 05 / 06 排期 |
| D3 | 美区 \$29.99 年 / \$4.99 月 / \$49.99 终身；国区 ¥68 / ¥12 / ¥98；免费 2 次导入 + 3 次 Watch 同步 + 1 次回执复制 | 票 01 常量（已落地） |
| D4 | `ai-defaults.json` 保持空 Key，走纯 BYOK + 粘贴导入，同步删掉 APPSTORE「已内置 DeepSeek」表述 | 票 07 |
| D5 | Watch 第 4 次会话起提示升级，Watch 端不接支付 | 票 04 |
| D6 | 待提供对外联系邮箱与版权主体名后托管 `docs/appstore/` | 票 07 / 08（人） |
| D7 | 桌面名 `动刻` / `DongKe`，商店名带 ASO 词 | 票 08（人） |

若要改配额或价格，改 `FreeQuotaPolicy.maxFree*` 三个常量与 `ProProductID` 的 SKU 字符串，并把对应单测一起改；改价不改代码（价格由 `Product.displayPrice` 动态读取）。
