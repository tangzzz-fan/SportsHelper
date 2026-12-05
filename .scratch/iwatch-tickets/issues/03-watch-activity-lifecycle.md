# 03 · 手表通道补「当前活动」语义（idle / workout / microDose）

Status: done（2026-12-06）

## 现象

点今日页「三分钟活动一下」，iPhone 侧正常倒计时，手表毫无反应；
而且手表屏幕上写着「本次训练已过期 / 请在 iPhone 上重新开始」。

## 本质

iPhone → Watch 只有 `WatchContext` 一种载荷，只能由训练断点派生；通道只能覆盖、
不能清空。于是 **微剂量发不进来**，同时 **上一份上下文的终态永久驻留**
（「已结束」「已过期」会一直挂着，正常待机态「请在 iPhone 上开始训练」只有
从没收到过上下文的设备才见得到）。

详见 `.scratch/findings/2026-12-06-watch-channel-is-snapshot-not-lifecycle.md`。

## 要改成的样子

载荷从「最后一份训练快照」变成「当前活动」：

```swift
WatchActivity(idle | workout(WatchContext) | microDose(MicroDoseMirror))
```

手表拿到活动后，由一个纯函数决定**这一帧到底显示什么**（`WatchActivityResolver`）：

| 活动 | 条件 | 显示 |
|---|---|---|
| nil / idle | — | 待机「请在 iPhone 上开始训练」 |
| workout | 进行中 + 当天 + `stepIndex < totalSteps` | 训练页 / 休息环 |
| workout | 已结束 / 跨天 / 越界 | **待机**（不再常驻「已过期」） |
| workout | 计划改版（当天进行中） | 保留「计划已更新」提示（要用户回手机处理） |
| microDose | `now <= endAt + 90s` | 只读镜像页（复用休息环） |
| microDose | 超过 `endAt + 90s` | 待机（手机不在了，别让它停在 00:00） |
| microDose | 畸形载荷（组数/时长 ≤ 0） | 待机 |

90 秒宽限是为了**相位切换不闪白**：手机每推进一组会重新广播，中途有几百毫秒
空窗，不能在那段时间闪一下待机页。

## 硬约束

1. **微剂量不许进 `WatchContext`，也不许写 `WatchContextStore`。**
   `SessionRecovery` 会拿 `WatchContext` + 日志反推会话，塞进去就造出假会话，
   训练天与完成率一起污染（ADR-0006 分账失守）。
2. **`idle` 不许清 `WatchContextStore`。** 那是会话结束后的日志补写凭据：
   手表日志常在会话结束之后才送达，清掉就再也还原不出会话。
3. 微剂量 **只读镜像**：手表不放按钮，手机是计时真相，避免两边计时分叉。

## Seam

`DongKeCore` 的 `WatchActivityResolver.display(_:now:calendar:)`（纯函数）。
App 层只做装配：手机在微剂量每次相位变化时广播，手表把结果画出来。

## 验收

- [x] 单测：idle / 进行中 / 已结束 / 跨天 / 越界 / 计划改版 六种输入各自的显示
- [x] 单测：微剂量三种边界（进行中、刚过 endAt 未过宽限、过宽限）
- [x] 单测：畸形微剂量载荷、以及判别位与字段不一致的畸形包 → 待机
- [x] 单测：`WatchActivity` 三种载荷编码往返 + 老版本 `context` 兼容
- [x] 单测：`afterLocalActivity` 四种输入（进行中 / 已结束 / 跨天 / 无缓存）
- [x] `DongKeCoreTests` 全绿（1048 条 / 109 套）
- [x] 模拟器：微剂量开始时手表出现镜像环（绿 00:33 → 橙 00:09 组间休息）；结束后回到待机
- [x] 模拟器：训练进行中做微剂量，做完自动回训练页
- [x] 模拟器：当天没训练时手表不再显示「本次训练已过期」

## Review

**规范轴**（两条硬违规 + 若干判断题）：
- `endActivity` 在 App 层做策略（读盘 + 判 resolver）→ 已下沉为 Core 的
  `WatchActivityResolver.afterLocalActivity(cached:now:)`，App 层只调一行。
  顺手把「能不能接手」提成 `isLive`，去掉「造两个对象比等值」取布尔的写法。
- 环内格式化（mm:ss / 播报文案 / 数字字号）两处各写一份 → 收进 `WatchRingFormat`
  与 `WatchRingMetrics.digitSize`。
- 判断题采纳：`WatchContextModel` 已不存上下文 → 改名 `WatchActivityModel`；
  `display(now:)` 纯转发 → 根视图直接调 resolver；微剂量页补上 VoiceOver 每 10 秒播报；
  删掉没人用的 `microDoseMirror`；`cache + idle` 两连调 → `endWorkout(_:)`。
- 未采纳：`WatchActivity` 改 associated-value enum。判别位是有意保留的（线上格式要稳），
  畸形组合由 resolver 一处兜住，并补了三条畸形用例。注释里重复叙述规矩的部分已删短。

**规格轴**：
- 「取消训练没发 idle」——**不成立**。产品里没有「放弃本次训练」这个动作，
  中途离开等于断点还在（`discard` 只服务「重新开始」且随即建新会话）。
  真正漏的是「设置里清空全部数据」：已补 `send(.idle)`。同时把文档措辞改准。
- 90 秒宽限是全局的，但正常做完由 `finish()` 立即发 idle，不会多挂 90 秒；
  已用 42 秒冻结场景反证（手机被别的 App 挂起时，环停在 00:00、到宽限才收起）。
- 微剂量不碰账本：`send(.microDose)` 只写内存载荷，`finish` 只写 `MicroDoseEntity`。
