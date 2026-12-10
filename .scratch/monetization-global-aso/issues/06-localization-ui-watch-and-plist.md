# 06: iOS / Watch UI 与 InfoPlist 双语 String Catalog

Status: in-progress（iOS 十屏 + 手表启动页走通，剩手表训练页逐屏看）
Blocked by: 05（已完成）

## What to build

为 `DongKe` 和 `DongKeWatch` 建立 `Localizable.xcstrings` 与 `InfoPlist.xcstrings`，实现系统设为英文（`en-US`）时全应用 13 屏 + 付费墙 + Watch 端 **0 中英混排**。

## 已落地（2026-12-10）

- `project.yml`：`developmentLanguage: en`（未本地化的地区回落英文）、
  `knownRegions` 由 `zh-Hans.lproj` 目录或 xcstrings 的 `zh-Hans` 条目带出。
- `DongKe/Resources/Localizable.xcstrings`（433 键）+ `InfoPlist.xcstrings`
  （`CFBundleDisplayName` / 麦克风 / 语音识别，en + zh-Hans）；
  `DongKeWatch/Resources/` 同构（38 + 1 键）。
- **键就是中文原文，`sourceLanguage: zh-Hans`**：把 900 多行 `Text("中文")`
  改成英文键等于全量重写界面，收益只有「键好看」。英文由 catalog 提供，
  中文走键回落，两条路径都不改文案。
- 动态拼出来的句子（`String` 变量 / 计算属性 / `switch` 返回）一律
  `String(localized:)`，静态 `Text("…")` 不动。
- `AppLanguage`（`DongKe/Localization/`）：UI 层唯一决定语言的地方，
  另带 `listSeparator` / `clauseSeparator` / `dateText(template:)` /
  `sets(_:)` / `weeksAgo(_:)` 五个本地化工具，避免为单复数上 plural 变体。
- Core 侧补语言参数（默认 `.zhHans`，既有测试零改动）：
  `PlanGenerator.makePlan(language:)`（计划标题、动作名、热身/收尾块名）、
  `OnboardingStep.title/subtitle(in:)`、`VoiceLevel.label/detail(in:)`、
  `SessionRecap.durationText(in:)`、`PredictionCalibration.headline(in:)`、
  `PlanProposal.Change.summary(in:)` / `PlanProposal.headline(in:)`、
  `PlanSource.name(in:)`、`ExercisePrescription.workoutDoseLine(load:language:)`。
- `AppShell.Tab` 的展示文案从 `rawValue` 拆成 `title`（`LocalizedStringKey`），
  rawValue 只留稳定键。
- 顺手修掉一个真实缺陷：`TabIsland` 原来叠在内容上（`ZStack` + 固定
  `padding(.bottom, 24)`），计划页底部按钮被盖住 → 改 `safeAreaInset`。
- `scripts/check-localization-keys.py`：UI 里每处 `String(localized:)` 都必须在
  对应 catalog 有键，插值键穷举 `%lld/%lf/%@` 组合匹配；缺键退出码 1。

## 验收清单

- [x] 英文系统语言走查（`-AppleLanguages (en) -AppleLocale en_US`）：
      引导 → 今日 → 计划 → 训练 → 休息 → 总结 → 记录 → 导入 → 设置 → 付费墙，
      逐屏看图修掉截断/挤压
- [x] 0 汉字残留（上述十屏，iOS）
- [x] `DongKeWatch` 46mm 英文启动页实拍（`Start the workout on iPhone`）
- [ ] `DongKeWatch` 训练 / 休息 / 微剂量 / 恢复选择四屏逐屏英文走查（42mm 与 46mm）
- [x] Core 说明句：十条剂量提案、减载周说明、微剂量理由、提醒标题与正文
- [x] 中文（`zh-Hans`）路径零改动：文案仍是原文，键回落即原文
- [x] 单文件行数与架构门禁全绿

## 边界与易错点

- **英文比中文长 30%–50%**：实际撞到的四处：`To-da-y` 徽章逐字换行（补
  `fixedSize`）、付费墙年订徽章被截成 `14-day fre…`（英文一律竖排方案卡）、
  底部四个法务链接挤成两行（改 `ViewThatFits`）、语音档位分段器写死
  `width: 186`（改 `fixedSize`）。
- **插值的格式说明符猜错不会崩，只会静默回落中文**：`\(Int)` 是 `%lld`、
  `\(String)` 是 `%@`、`\(Double)` 是 `%lf`。收尾靠
  `scripts/check-localization-keys.py` + 英文截图双保险。
- **`data` 里的中文不归 catalog 管**：计划标题、动作名、星期名、
  微剂量理由都是 Core 生成的数据，只能走 `language` 参数或 `AppLanguage.text`。
  这条踩过一次：`PlanGenerator` 的标题曾是写死的中文。

## 未完成（下一票或本票余下）

1. **Watch 训练 / 休息 / 微剂量 / 恢复选择四屏逐屏英文走查**：catalog 已备，
   启动页实拍已验；其余四屏要 iPhone 起一节会话才推得出去，今晚没做。
2. **英文语音未实听**：`SystemSpeechRenderer` 已按语言取 `en-US` 音色、
   英文不走音条库，但「念得对不对」只能上模拟器听一遍（`DK_VOICE_CLIPS=0`）。
3. 历史记录里的 `SessionEntity.title` 是落库时的中文快照（老数据），
   新数据已按语言写；不做数据迁移。
4. `PlanView` 里「周四」那行英文标题会折成两行——`Today` 徽章占了宽度。
   不算截断，但商店截图前值得再收一版。

## 拍板记录

- 开发语言取 `en`（未本地化地区回落英文，符合出海定位），
  catalog 的 `sourceLanguage` 取 `zh-Hans`（键是中文原文）。
  两者不同是刻意的：前者决定「没有对应语言时给谁看」，后者决定「键用什么语言写」。
