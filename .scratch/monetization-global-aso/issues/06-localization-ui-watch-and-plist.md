# 06: iOS / Watch UI 与 InfoPlist 双语 String Catalog

Status: needs-info
Blocked by: 05

## What to build

为 `DongKe`（70 个含中文 Swift 文件 / 713 行）和 `DongKeWatch`（12 个含中文 Swift 文件 / 128 行）建立 `Localizable.xcstrings` 与 `InfoPlist.xcstrings`，实现系统设为英文（`en-US`）时全应用 13 屏 + 付费墙 + Watch 端 **0 中英混排**。

## 涉及文件

- `DongKe/Resources/Localizable.xcstrings` & `DongKe/Resources/InfoPlist.xcstrings`
  - `CFBundleDisplayName`：`zh-Hans` → `动刻`，`en` → `DongKe`
  - `NSMicrophoneUsageDescription` & `NSSpeechRecognitionUsageDescription`：地道英文隐私用途说明（遵循 5.1.1 规范）
- `DongKeWatch/Resources/Localizable.xcstrings` & `DongKeWatch/Resources/InfoPlist.xcstrings`
- `project.yml`（确认 `knownRegions` 包含 `en` 与 `zh-Hans`，`developmentRegion` 与 String Catalog 对齐）
- `DongKe/Features/` 全量视图（Onboarding 5 屏、Today、Workout、Rest、Summary、Plan、Import、Library、History、Settings、Paywall）与 `DongKe/Services/NotificationService.swift`（提醒标题与动作名本地化）
- `DongKeWatch/` 全量视图（`RootView`、`WatchWorkoutView`、`WatchRestView`、`WatchMicroDoseView`、`WatchResumeChoiceView`、`WatchNotificationHandler`）

## 验收清单

- [ ] 用英文系统语言启动模拟器（`-AppleLanguages (en) -AppleLocale en_US`），走查全部主链路：
  - 引导 5 屏 → 今日页 → 粘贴英文 AI 计划 → 校对页 → 开始训练 → 休息倒计时 → 完成总结 + 回执 → 记录页 → 动作库 + 动作详情 → 设置页 + 付费墙
  - 每一屏截图检查 **0 汉字残留、0 按钮文字截断/重叠**（英文词通常比中文长 30%–50%，重点检查 `TabIsland`、底部双按钮、`RestSheetView` 与 `WatchRestView`）
- [ ] `DongKeWatch` 在英文 watchOS 模拟器（42mm 与 46mm）编译并通过走查
- [ ] 切换回简体中文（`zh-Hans`），全部文案与原有体验 100% 一致
- [ ] 单文件行数与架构门禁全绿

## 边界与易错点

- **英文字符串膨胀防截断**：中文 2 字（`今日`/`计划`/`记录`/`完成`）变英文 `Today`/`Plan`/`History`/`Done` 容易撑破固定宽度容器（如 `SettingsSheet` 的 `.frame(width: 186)` 分段选择器、Watch 的 42mm 按钮），必须逐个在模拟器检查并放开弹性布局。
- `AppShell.Tab` 的 rawValue 目前直接做展示文案（`case today = "今日"`），需改成独立 `localizedTitle` 计算属性。
