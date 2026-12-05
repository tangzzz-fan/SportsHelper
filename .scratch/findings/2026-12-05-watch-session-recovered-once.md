# 「补一次会话」把会话永久定在第一组

日期：2026-12-05
位置：`DongKe/Services/WatchLogInbox.swift`、`DongKeCore/Workout/SessionRecovery.swift`

## 前因

记录页同一张卡片上两个数字互相矛盾：Watch 回传的组让「本周有效组」涨了，
「训练天 / 连续」不动。根因是 `SessionEntity` 只在 `WorkoutSession.persist()`
（记一组、结束）时写，会话开始那一刻不落账；整节都在 Watch 上记的会话，
iPhone 侧永远没有会话实体。

## 本质

修法是用缓存的 `WatchContext` 反推会话。但第一版写着「同一批日志只补一次」，
用 `Set<UUID> recoveredSessions` + `SessionStore.contains` 双重短路。

而 **Watch 是一条一条发的**：`WatchLogSender` 每条 `transferUserInfo`，
iPhone 每收一条就 `drain()`。于是第一批只有 1 组，会话就按 1/N 写死，
后续 11 条全部只进 `SetLogStore`。`isCompleted`（`completedSets >= plannedSets`）
永远为假，训练天仍然不涨——**修完症状没变**。

同一个短路还掩盖了第二个错：分母数的是 `checkpoint.steps` 里的 `.set`，
而 `addExtraSet` 会往同一个 `script` 插额外组（`setIndex > 计划组数`），
额外组因此被算进分母，ADR-0006 从一个新入口失守。

## 证据

| 项 | 内容 |
|---|---|
| 第一次端到端 | 一次灌 12 条日志 → 会话 12/12、训练天 0/3 → 1/3（假通过） |
| 复核发现 | `WatchLogInbox:52-54` 先 `insert` 再 `contains`，首批 2 组后不再更新 |
| 真实路径 | `WatchLogSender.swift:12` 每条一次 `transferUserInfo`；`WatchSyncService.swift:105` 每条一次 `drain()` |
| 修复 | 去掉进程内记忆，每次收包按「已到全部」重算并 `upsert`；已存在的会话不改来源 |
| 分母 | 改数「`setIndex <= 计划组数`」的 `.set`，额外组排除；结束时间只看计划内日志 |
| 分段端到端 | `partial` → 12/2；`rest` → 同一行 12/12、会话总数不变、训练天 1/3 → 2/3、连续 1 → 2 |
| 单测 | 1018 条全绿（新增 11 条，含「逐条到达每次都重算」「序列里的额外组不抬分母」） |

## 代价

写这个修复用了一轮工具调用就写出「能跑通」的版本，**但那次跑通是假的**：
验收样本把 12 条日志一次性灌进 outbox，正好绕开了真实的逐条到达路径。
真正暴露它的是 `code-review` 的 Spec 轴——省掉这一步，缺陷会带着
「已验证」的标签合进 main，而且要等到有真机、用户练完一整节之后才会发现
训练天还是不涨。

## 如果重来

端到端样本要照**对端的发送粒度**造，不是照自己方便造。这里对端是一条一条发的，
样本就必须分两次、隔一次重启——否则验的是一条不存在的路径。
另一个信号：任何「只做一次」的短路（`Set` 记忆、`contains` 守卫）在
「同样的事会重复发生 N 次」的链路上，都要先问一句「第二次该不该也生效」。
