# 05: Core 与 58 动作库英文层、英文解析与播报

Status: done（2026-12-10；英文语音与 App 层接线随票 06 一起收口）
Blocked by: —

## 进度（2026-12-10）

| 片 | 内容 | 提交 | 验证 |
| :--- | :--- | :--- | :--- |
| 1 | `CoreLanguage` + `LocalizedNames` + `ExerciseCatalogEN`（58 条）+ `renamed(_:language:)` + 三处英文解析缺口 | `fa788e3` | Core 1102 / 118 |
| 2 | `WorkoutAnnouncement.text(in:)`、Builder 语言化、`SessionNarrative` 英文两句 | `50f195d` | Core 1108 / 119 |
| 3 | 英文 `TrainingReceipt`、英文 `AIPromptBuilder`、`PlanBriefParser` 英文兜底 | `becf820` | Core 1115 / 120 |
| 4 | `VoiceService` / `SystemSpeechRenderer` 选 `en-US` 系统音色并实测 | 票 06 | 日志 `Samantha`，`Squat, set 1 of 4, 12 reps` 4.01 秒念完 |
| 5 | App 层把 `.current` 传进播报与计划名投影 | 票 06 | `PlanLocalization` + Core 1120 / 120 |

### 第一片顺带修掉的三个真缺陷（探针实测发现）

1. `renamed` 把英文动作名强行覆写成中文 —— 英文用户粘 `Squat 4x12` 会看到「深蹲」。
2. 休息写在数字前面的英文习惯（`90s rest` / `(60s rest)`）根本不认，所有英文计划的休息时长都停在默认 60 秒。
3. 表格「次数」列写 `45 sec` 当成 45 个（平板支撑被练成做 45 次）；`3 sets of 10 per side` 丢次数。

### 两处口径说明

- **Core 不引 `.xcstrings`**：spec §4.2 写的是 `String(localized:bundle:)`，这里改用「显式 `CoreLanguage` 参数 + 代码内双语表」。理由是 1100 多条单测不该依赖宿主机语言，且 `DongKeCore` 目前没有资源包；UI 层的 `.xcstrings` 仍按票 06 做。
- **英文口令 ≤8 词**（中文仍按 32 字）：TTS 念长了会被下一条提示截断。时长两分钟内一律说 `seconds`，`min` 容易被念糊。


## What to build

在不破坏 `DongKeCore` 纯 Foundation 分层及既有全部中文单测的前提下，为 `DongKeCore` 建立完整的 `en` 英文能力层：58 动作库英文文案、粘贴解析英文保真、AI 提示词与回执英文输出、`PlanBriefParser` 英文兜底、以及英文短口令播报。

## Seam 与涉及文件

- `DongKeCore/Localization/CoreLocale.swift`（`CoreLanguage: zhHans | en` 判定与 `Bundle.dongKeCore` 查找，支持测试显式传入 `language:` 避免依赖宿主机系统语言）
- `DongKeCore/Models/ExerciseCatalogEN.swift`（58 个内置动作 `id` 的地道英文 `name` / `cues` / `mistakes` / `regressionName` 映射表，拆文件确保 ≤ 500 行）
- `DongKeCore/Models/ExerciseCatalog.swift`、`BodyPart.swift`、`Muscle.swift`、`Weekday.swift`、`SetTarget.swift`、`ProfileModels.swift`（提供 `localizedTitle(for:)` / `doseText(for:)` 等双语输出，原中文属性继续保留兼容旧测试）
- `DongKeCore/Parsing/PlanImportService.swift`（修复 `renamed(_:)` 硬覆写为中文 `entry.name` 的问题，按目标语言输出对应动作名）
- `DongKeCore/Import/DraftLineScanner+Text.swift` & `DraftLineScanner+Dose.swift`（补齐英文 ChatGPT 常见计划格式单测与正则边界：`Day 1: Upper Body`、`- Push-ups: 3 sets of 12 reps (60s rest)`、`3x12`、`Superset`、`Markdown table`）
- `DongKeCore/AI/AIPromptBuilder.swift` & `DongKeCore/AI/PlanBriefParser.swift`（英文提示词模板 + 英文一句话关键词解析兜底）
- `DongKeCore/Workout/TrainingReceipt.swift`、`SessionNarrative.swift`、`WorkoutAnnouncementBuilder.swift`（英文回执、英文总结一句话、英文简短语音口令 ≤ 8 词）
- `DongKe/Services/SystemSpeechRenderer.swift` & `VoiceService.swift`（英文系统自动选用 `en-US` 系统高音质 `AVSpeechSynthesisVoice`，跳过中文 `.wav` 音条库）

## 验收清单

- [ ] `DongKeCoreTests/LocalizationCoreTests.swift` 钉死：
  - 58 个 `ExerciseLibrary.all` 的 `id` 在 `ExerciseCatalogEN` 中 **100% 命中、无空 `name` / 空 `cues` / 空 `mistakes`**
  - 5 段真实 ChatGPT 英文居家减脂/力量计划粘贴测试 100% 解析成功且动作名保持英文（不出现任何汉字）
  - 英文 `TrainingReceipt`、`SessionNarrative`、`WorkoutAnnouncement` 输出正则校验 **0 汉字残留**
- [ ] 原有全部 `DongKeCoreTests` 中文单测 **100% 保持全绿**（零回归）
- [ ] 英文模拟器实测播报清晰自然、尊重静音键、不卡顿

## 边界与易错点

- 不要在 `ExerciseEntry` 构造器强行改签名导致 58 处手改冲突；用独立 `ExerciseCatalogEN` 字典按 `id` 查表 + 单测防漏，改动面最小且最干净。
- `ExerciseAliasResolver.aliases` 仍是全仓唯一别名表，如需补英文别名只增不重。
