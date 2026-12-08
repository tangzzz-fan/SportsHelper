# 04: 导入、Watch 同步、回执与减载门禁接线

Status: needs-info
Blocked by: 01, 02, 03

## What to build

将 `FreeQuotaPolicy` 与 `PaywallSheet` 精准接入 4 处高价值业务入口，在不打断训练执行流的前提下跑通「免费体验魔法 → 触达上限 → 温和弹付费墙 → 购买即刻继续」完整闭环。

## 涉及文件

- `DongKe/Features/Import/ImportView.swift` & `DongKe/Features/Plan/QuickAIPlanSheet.swift` & `DongKe/Features/Import/PlanReviewView.swift`
  - 点击识别/生成前评估 `FreeQuotaPolicy.evaluate(feature: .unlimitedImport, ...)`；若 `.requiresPro` 弹 `PaywallSheet`
  - 仅在 `PlanReviewView` 真正保存且 `shouldConsumeImport(source:)` 为真时递增 `importCount`
  - 剩余免费次数 ≤ 1 时在按钮下方温和提示（不骚扰）
- `DongKeCore/Watch/WatchActivity.swift` & `DongKe/Services/WatchSyncService.swift` & `DongKeWatch/RootView.swift`
  - `WatchActivity` 增加 `.proRequired` 枚举分支（纯 Codable，向后兼容旧解码）
  - 新训练会话首次推送 `WatchContext` 时校验 `.watchSync`；同一 `sessionId` 不重复扣次数；超限后下发 `.proRequired`，`WatchRootView` 展示温和引导页「在 iPhone 上的动刻升级 Pro，解锁无限腕上跟练」，iPhone 端训练正常进行
- `DongKe/Features/Summary/ReceiptSheet.swift` & `DongKe/Features/Import/AIGenerateCard.swift`
  - `ReceiptSheet` 第 2 次点「复制」前校验 `.trainingReceipt`；`AIGenerateCard` 勾选「带上最近 4 周记录」时对免费用户提示并弹出 `PaywallSheet`
- `DongKe/Features/Settings/SettingsSheet.swift`（`deloadCard`）
  - 免费用户拨动「减载周」开关时保持关闭并弹 `PaywallSheet`，购买成功后自动打开
- `LocalCounters.shared.increment(...)` 在展示付费墙、关闭、购买成功、恢复购买时计数

## 验收清单

- [ ] 完整验证 4 条免费→付费路径：
  1. 粘贴导入保存 2 次成功 → 第 3 次弹 `PaywallSheet` → 沙盒购买后自动放行继续识别
  2. Watch 会话同步 3 次成功（同一次会话中途重启/重连不重复扣次）→ 第 4 次新会话 Watch 显示温和升级引导、iPhone 训练零报错
  3. 回执第 1 次复制成功 → 第 2 次弹 `PaywallSheet`；AI 带 4 周回执开关同理
  4. 减载周开关免费态弹 `PaywallSheet`，Pro 态自由切换
- [ ] **负向护栏验证**：本地 `PlanGenerator` 引导排课与 `PlanAdjustView` 永久免费；训练执行页与组间休息页全程 0 付费墙打断
- [ ] `DongKeCoreTests` 全绿（含 `WatchActivityTests` 覆盖 `.proRequired` 编解码与解析）且 `DongKeWatch` 编译通过

## 边界与易错点

- Watch 同步去重必须按 `sessionId` 记录，不能在每次 `send(context)`（每组都会调用！）时扣次，否则练 1 节课第 4 组就把 3 次体验扣完了。
- 购买完成后要给用户顺滑续接动作，不要让用户关掉付费墙后再迷茫点两遍。
