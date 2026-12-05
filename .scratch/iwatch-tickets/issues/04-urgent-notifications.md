# 04 · 通知按时效性投递（PRD「通知级别」P0）

Status: done（2026-12-06）

## 为什么有这一票

`docs/PRD.md`「通知级别」一行是 **P0**：训练提醒与休息结束提醒采用 time-sensitive，
以尽可能穿透专注模式。实际代码里两类通知都是默认级别，全仓没有一处
`content.interruptionLevel`；而 `com.apple.developer.usernotifications.time-sensitive`
却挂在**手表** entitlements 上（手表不排通知，只展示），已于同日删除。

## 做法

| 层 | 改动 |
|---|---|
| Core | 新 `NotificationUrgency { standard, timeSensitive }`；`RestEndNotification` 与 `ReminderSpec` 都带 `urgency`，默认 `.timeSensitive` |
| App | `NotificationService` 把 `urgency` 映射成 `UNNotificationInterruptionLevel`（`.timeSensitive` / `.active`），两类通知共用这一个映射 |
| 签名 | `DongKe/DongKe.entitlements` 加 `time-sensitive`（**iOS** 端，这才是发送方）；后台需给 `app.dongke.ios` 勾该能力 |
| 排障 | `center.add` 从 `try?` 改成带日志的 `add(_:)`——没开能力时 add 会报错，过去被吞掉，症状是「通知就是不响」查不出原因 |

顺手修了一个会误导验证的地方：`AppShell` 的预览会话没接 `restNotifications`，
于是 `DK_PREVIEW=rest` 的休息页**永远不排**「休息结束」，去验通知的人会得到
「没响」的假结论（本轮就踩了）。现在预览会话与生产一样注入。

## 验收

- [x] 单测：`RestNotificationBuilder` 产出 `.timeSensitive`
- [x] 单测：`ReminderPlanBuilder` 产出的 spec 全部 `.timeSensitive`
- [x] 单测：`.standard` 仍可表示（将来非提醒类通知不该被顺手标成时效性）
- [x] 全量 1051 条 / 110 套全绿
- [x] 变异：两类通知默认值改回 `.standard` → 2 条测试立刻红
- [x] 系统级：模拟器 `PendingNotifications.plist` 里 4 条请求 `InterruptionLevel` 全为 2
      （其中 1 条 `TriggerTimeInterval≈70s` 是休息结束，3 条是周提醒）
- [x] 系统级：切后台等 80 秒，`DeliveredNotifications.plist` 出现 1 条 `level 2` ——
      这就是「到点」+「时效性」两条一起证掉

## 仍需真机

- 专注模式下的实际穿透效果（模拟器没有专注模式）；
- 后台被杀后的投递、抬腕镜像。

## Review

**规范轴**（抓到两处，已改）：
- **scope creep + 真行为变更**：我在休息结束那条上顺手加了
  `categoryIdentifier = NotificationCategory.workout`。那个分类挂着「已开始」动作
  （`WatchNotificationHandler` 会发 start 意图），休息中弹出来被点一下就会开新会话。已删。
- **空断言**：原用例只写 `standard != timeSensitive`，证明不了任何事。改成锁语义：
  `requestsTimeSensitiveDelivery`——App 层只读这个属性选系统级别，重复的 switch 也一并去掉。
- `NotificationUrgency` 去掉无用的 `String` 原始值（从未序列化）。`.standard` 保留：
  PRD 明确「将来出现高频提醒不该滥用时效性」，注释写明目前无调用者。
- 未采纳：「`add(_:)` 名字不达意」——它与 `UNUserNotificationCenter.add` 对齐，读起来更直；
  把 `urgency` 从 `ReminderSpec` 挪到 App 层会违反 §5（seam 必须落在 Core）。

**规格轴**（两条结论）：
- 全仓只有 2 处 `UNMutableNotificationContent`（周提醒、休息结束），都已设级别；无 Critical。
- **已知限制**：休息结束的排程失败只进 os_log（`scheduledCount` 只统计 `dk.plan.`，
  设置页显示的是周提醒条数）。比原来的 `try?` 强，但没有 UI 可见性——真机上如果
  entitlement 没生效，仍然只能靠 Console 的 `通知排程失败` 定位。
- **副作用（接受）**：预览会话注入通知服务后，`DK_PREVIEW=rest|workout` 在已授权时会真的
  排/清通知，走查时可能弹横幅。不注入就会重现本轮的假阴性（明明没排，看起来像没响）。
- 既有事实未动：`DongKeCore/Scheduling/NotificationCategories.swift` 里 `import UserNotifications`
  （watchOS 也有该框架，两端都能编）。
