# 05: Core 与 58 动作库英文层、英文解析与播报

Status: needs-info
Blocked by: spec §8 D2（确认 1.2.0 是否含双语出海）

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
