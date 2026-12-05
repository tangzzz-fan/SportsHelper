# iWatch Phase 1 走查（模拟器）

日期：2026-12-05
环境：watchOS 27.2 runtime；`Apple Watch Series 12 (46mm)`（`EBAB9F31-…`）与
`iPhone 18 Pro Max`（`0AD87D4A-…`）配对；另用 `Series 12 (42mm)`（`CB664EFD-…`）验小屏排版。
构建：`xcodegen generate` → `xcodebuild -scheme DongKeWatch build`（watch 模拟器 destination）。

**这一轮的结论先说**：配对收发是通的，倒计时准，锁屏回来不会算错。
**但按钮点击、通知到点、VoiceOver 三项在 headless 模拟器上无法注入**，必须实体手表。

## 已验（有截图）

| # | 场景 | 结果 | 证据 |
|---|---|---|---|
| 1 | 动作页显示动作名 / 第 N 组共 M 组 / 目标 | ✅ | `w15-setpage.png`：上肢与核心 / 俯卧撑 / 第 1 组，共 3 组 / 10 次 |
| 2 | 倒计时准确度 | ✅ 优于 ±2 秒 | 同一进程内 t=6s 显示 01:25、t=67s 显示 00:24；**墙钟差 61 秒 = 显示差 61 秒**，误差来自向上取整的 1 秒 |
| 3 | 跨进程「锁屏回来」按绝对时间重算 | ✅ | 休息剩 60 秒时杀进程，等 70 秒重启：直接回动作页，**没有负数时间、没有卡在 00:00** |
| 4 | 休息结束自动回到动作页 | ✅ | 90 秒休息跑完后页面自动切回动作页 |
| 5 | 组号递进 | ✅ | 手机端记完第 1 组后，手表显示「第 2 组，共 3 组」 |
| 6 | iPhone → Watch 上下文（WCSession） | ✅ **首次打通** | 手机 `DK_PREVIEW=rest` 广播，手表冷启动收到 `restEndsAt = now+60`、`restTotalSeconds = 75`，环按 61/75 画出 |
| 7 | 42mm 小屏排版 | ✅ | `watch-ring-42.png`：标题两行、数字、两个按钮均不截断、不贴边 |

## 未验（原因明确）

| # | 场景 | 为什么现在做不了 |
|---|---|---|
| 8 | 点「+15 秒」延长 | 模拟器是 headless（`Simulator.app` 未运行），没有触控注入通道；`simctl` 不提供 tap。运算本身由 `RestProgressTests.extendGrowsTotal` 覆盖，**但按钮命中区与点击链没验** |
| 9 | 点「完成本组」跳过休息 | 同上 |
| 10 | 通知到点 ±5 秒、点通知进入 App | **到点已验（2026-12-06）**：`DK_REQUEST_PROVISIONAL=1` + `DK_PREVIEW=rest` 排一条 70 秒的休息通知，把 App 切后台等 80 秒，系统库 `DeliveredNotifications.plist` 出现 1 条 `InterruptionLevel=2`（时效性）。**点通知进入 App 仍未验**（要触控）。详见 `issues/04-urgent-notifications.md` 与 `.scratch/findings/2026-12-06-notification-delivery-cannot-be-verified-headless.md` 的补充段 |
| 11 | VoiceOver 读出「第 1 组，共 4 组，目标 12 次」与每 10 秒播报 | 需要开 VoiceOver 并听音频，模拟器没有音频回采 |
| 12 | 触觉时机 | 模拟器无触觉 |

## 方法上的一个坑（值得记）

想单独验「休息中冷启动」时，直接往手表 App Group 里塞一份 `watch-context.json` **不成立**：
`WCSession` 会保留上一次的 `receivedApplicationContext`，手表一激活就 `apply()` 它，
把手工塞的缓存覆盖掉。表现是「明明写了 restEndsAt，启动却是动作页」，很容易误判成产品缺陷。

正确做法是让手机端真的进入那个状态再广播（`DK_PREVIEW=rest`）。
这也说明**缓存不是真相来源，`receivedApplicationContext` 才是**——两者由同一条流写入，
生产中不会分叉，所以不构成缺陷。

## 与 Phase 1 原文的差异

- 原文第 2 条写「训练页显示第 1 组，共 4 组，12 次」；本机计划是「上肢与核心 / 第 1 组，共 3 组 / 10 次」。
  数字不同是因为计划内容不同，**格式与位置一致**。
- 原文第 4 条「倒计时结束后自动进下一组」：手表侧不会自己推进组号，组号由 iPhone 记组后随上下文下发。
  实测手机记完一组后手表确实显示第 2 组，链路成立，但「手表单方面自动进下一组」这个说法是错的。
