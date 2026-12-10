# 06: iOS / Watch UI 与 InfoPlist 双语 String Catalog

Status: done（2026-12-10；iOS 十屏 + 手表四屏 + 英文语音全部走查完毕）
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
- `scripts/check-localization-keys.py`：从「只查 `String(localized:)`」扩到
  **所有含汉字的字符串字面量**（`Text` / `Button` / `accessibilityLabel` 这些直接参数
  也在内）。字面量提取器会跳过插值里的嵌套引号，否则
  `Text("上一版里 \(x.joined(separator: "、")) 标过疼…")` 会被切成碎片误报。
  不归 catalog 管的文件走 `SKIP_FILES` 白名单，每条都要写理由（示例数据、日志、
  DEBUG 语音替身）。**缺键时只回落中文不报错**，所以这道门禁是必要的，不是装饰。
  变异验证：删掉 `完成本组` / `组间休息` 两个键，脚本报 4 处并退出码 1。

## 验收清单

- [x] 英文系统语言走查（`-AppleLanguages (en) -AppleLocale en_US`）：
      引导 → 今日 → 计划 → 训练 → 休息 → 总结 → 记录 → 导入 → 设置 → 付费墙，
      逐屏看图修掉截断/挤压
- [x] 0 汉字残留（上述十屏，iOS）
- [x] `DongKeWatch` 46mm 英文启动页实拍（`Start the workout on iPhone`）
- [x] `DongKeWatch` 训练 / 休息 / 微剂量 / 恢复选择四屏逐屏英文走查（42mm 与 46mm）
      证据：`shots-watch/en-{workout,rest,microdose,resume,pro}-{42,46}.png`
- [x] 英文语音实测：`speak prio` 日志打出 `Squat, set 1 of 4, 12 reps`，
      音色 `Samantha (en-US, quality 1)`，4.01 秒念完（`done seconds=4.01`）
- [x] `PlanView` 周四一行不再折行：星期改三字母缩写（`Thu`），Today 徽章不再挤压标题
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

## 收尾这轮修掉的五个真缺陷（2026-12-10）

走查不是「看一眼」——四屏逐屏看下来，五个都是会真的被用户撞到的：

1. **手表剂量文案整句中文**：`WatchSetSummary` 用 `target.doseText`（默认 `.zhHans`），
   英文腕上显示「10 次 each side」。改走 `doseText(in: .current)`，catalog 里
   `每侧 %@` 负责「each side」。
2. **手表四个键缺失**：`完成本组` / `+15 秒` / `组间休息` / `休息剩余` 在手表 catalog
   里没有，英文界面直接回落中文。补齐（`组间休息` 取短词 `Rest`，胶囊只放得下这个词）。
3. **42mm 休息页两个按钮被裁**：`+15 sec` + `Complete this set` 并排超宽，左右两端
   都被切掉。休息页的按钮改用 `完成`（`Finish`），训练页仍用 `完成本组`。
4. **恢复选择页顶部撞系统时间**：居中的 `Last session didn't finish` 与右上角时间重叠，
   42mm 更明显。英文缩成 `Unfinished` + 左对齐 + 单行。
5. **播报语言没透传**：日志实测英文界面念的是「深蹲，第 1 组，共 4 组，12 次」。
   `SpeechCueCoordinator.announce` 一直用 `announcement.text`（默认中文），
   `WorkoutVoiceSession` 也没把语言传下去。现在 `announce(_:language:)` 成形文本，
   voice session 与试听都传 `AppLanguage.current`。

### 附带：计划里的动作名按语言投影

计划数据里存的是**生成那一刻**的动作名。老计划与示例计划都是中文，英文界面会在
计划页、剂量建议卡、训练页露出「深蹲 4 sets → 2 sets」。`PlanLocalization` 在读计划
时投影一次（只在这个方向改：英文界面 + 名字含汉字 + 命中内置库），
`ActivePlanProvider.raw` 是唯一入口，播报 builder 复用同一个函数。
中文界面完全不动——导入的英文计划不会被改写成中文名。

### 取舍：环内长动作名会截断

休息页与微剂量页的动作名在环顶部，弦宽只有约 0.6 个直径。给两行额度会让第一行
横穿弧线（实测 `Single-leg Romanian deadlift`），所以保持单行 + 截断
（`Single-leg Romanian dea…`）。秒数与组数才是抬腕要看的东西。

## 走查环境（复现用）

`DK_WATCH_DEMO=workout|resume|microdose|pro`（手表启动环境变量，DEBUG）直接把画面
钉住；`DK_WATCH_DEMO_REST=1` 仍是直接起 90 秒休息。走查模式下
`loadFromCache()` 与 `WatchSyncService.activate()` 都会跳过——激活回调会拿手机上的
旧快照把画面盖掉（第一次跑就踩了，日志里 `onChange kind=workout` 紧跟着 `idle`）。

## 拍板记录

- 开发语言取 `en`（未本地化地区回落英文，符合出海定位），
  catalog 的 `sourceLanguage` 取 `zh-Hans`（键是中文原文）。
  两者不同是刻意的：前者决定「没有对应语言时给谁看」，后者决定「键用什么语言写」。
