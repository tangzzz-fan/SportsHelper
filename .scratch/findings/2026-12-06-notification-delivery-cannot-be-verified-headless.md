# 通知「到点」在 headless 模拟器上验不出来（2026-12-06）

## 前因

W1.2 的「通知到点」一直标着「未验」。想在模拟器上补掉：模拟器其实给了两个现成钩子——
`DK_REQUEST_PROVISIONAL=1`（免弹窗拿到 provisional 授权）、`DK_PREVIEW=rest`（直接起休息页，
`completeSet()` → `startRest()` → `saveCheckpoint()` → `scheduleRestEnd()`）。

## 试了什么

1. `DK_REQUEST_PROVISIONAL=1 DK_PREVIEW=rest` 启动，等 70 秒 → 通知中心里的
   `DeliveredNotifications.plist` 仍是空的。
2. 换成「排程后 6 秒把 App 切后台」（`simctl launch com.apple.Preferences`），再等 70 秒
   → 仍为空。

## 能看到的事实

- 排程**确实落到了系统**：启动瞬间日志 `Got 3 pending notification`，
  且系统目录 `Library/UserNotifications/<uuid>/PendingNotifications.plist` 被改写。
- 送达**看不到**：`DeliveredNotifications.plist` 始终为空（`$objects` 只有 `$null`）。

## 为什么这不等于「到点坏了」

两种可能都成立，headless 分不出来：

- **前台丢弃是设计如此**：App 在前台时系统不把通知投进通知中心，除非 delegate 的
  `willPresent` 返回展示选项。本项目没实现——训练时用户正看着休息页，本来也不需要横幅。
- **provisional 授权可能没拿到**：`requestProvisionalForTesting()` 的返回值被
  `_ = try?` 吞掉了，没有任何日志；授权失败时通知会被静默丢弃，看起来和「没到点」一模一样。

## 代价

- 这一项在模拟器上多花了两轮共约 3 分钟等待，且两次「空结果」都会诱使下一个人得出
  「通知系统有问题」的错误结论。
- 真实结论仍然要真机：锁屏 → 到点 → 抬腕看镜像 + 听声音。

## 如果重来

- 验「到点」之前先确认授权：把 `requestProvisionalForTesting()` 的结果打到日志
  （`notificationStatus=`），授权不明确就不要看送达记录，否则空 plist 无法解释。
- 前台/后台分开验，并且**先把 App 切后台再等**——前台那一次注定是空结果，白等。
- 送达记录的位置是有用的：`<sim>/data/Library/UserNotifications/<app-uuid>/DeliveredNotifications.plist`，
  `PendingNotifications.plist` 同目录，可以脚本化判读。但只在授权明确时才有意义。

## 补充（同日，已破）

上面两个「解释」里有一个是真的缺陷，另一个是设计：**`AppShell` 的预览会话从来没接
`restNotifications`**，所以 `DK_PREVIEW=rest` 的休息页压根不排通知——不是系统没投递，
是我们没请求。补上注入后：

- `PendingNotifications.plist` 里出现 4 条请求（1 条 `TriggerTimeInterval≈70s` + 3 条周提醒），
  `InterruptionLevel` 全为 2；
- 切后台等 80 秒，`DeliveredNotifications.plist` 出现 1 条 `level 2`。

所以「到点」在模拟器是**可以**验的，前提是：(1) 预览路径与生产一样注入通知服务；
(2) 验送达必须把 App 切后台，前台那次注定是空结果。

这条例子的真正教训：空 plist 既可能是「没送达」，也可能是「没请求」。看到空结果先证
请求存在（pending 里有它），再谈送达。
