# 01 — 只有 Watch 日志的会话，iPhone 侧要补出会话记录

Status: resolved
Blocked by: —
Type: bug
Spec: `.scratch/iwatch-tickets/TICKETS.md`（W2.4 的已知限制）、`docs/specs/IWATCH.md` §5

## 现象

记录页同一张卡片上两个数字互相矛盾：

- 「本周有效组」把 Watch 回传的组算进去了（`SetLogStore.recentLogs` → `DoseReport`）
- 「训练天 / 连续」没算（`SessionStore.completedDaysThisWeek` / `streakDays` → `SessionEntity`）

## 本质

`SessionEntity` 只在 `WorkoutSession.persist()` 时写，而 `persist()` 由
`appendLog`（iPhone 上记一组）和 `finish()` 触发。**没有「会话开始」那一笔**。
所以只要这一节的组全在 Watch 上记、iPhone 侧一组没记过，`SessionEntity` 永远不存在，
训练天就永远不涨。这不是并发或时序偶发，是模型里少了一个写入者。

`WatchLogInbox.drain()` 在没有活跃会话时直接 `SetLogStore.addIfAbsent`，日志不丢但会话事实缺失。

## 修法

用 App Group 里缓存的 `WatchContext`（含 `dayTitle` 与 `checkpoint.steps`）反推这条会话：

- 分母 = `checkpoint.steps` 里 `.set` 的条数（`WorkoutFlowModel.plannedSets` 同一口径）
- 已完成 = `SessionLedger`（ADR-0006：额外组不进完成率）
- 标题 = `context.dayTitle`，开始时间 = `checkpoint.startedAt`
- 结束时间只在规定组全记完时给，没做完就是没结束

**上下文不属于这批日志的会话时不造会话**（决策已确认）：不知分母就不判「这一节练过没有」，
宁可训练天少计一次，也不凭空写一个 100% 完成率。日志本身照常落库。

## 验收

- [x] 单测：同会话上下文 → 反推正确；上下文缺失 / 会话不符 / 无 steps / 空日志 → 不造
- [x] 单测：额外组不抬高完成率（ADR-0006）——并且不抬高**分母**（`addExtraSet` 会往序列里插 `setIndex > 计划组数`）
- [x] 单测：日志跨两个会话 → 不造（不能混分母）
- [x] 单测：逐条到达时每次都按「已到全部」重算，不停在第一组
- [x] `DongKeCoreTests` 全绿：1018 条 / 107 套
- [x] 模拟器分段走查：`DK_SEED_WATCH_LOGS=partial` → 12 组里只到 2 组，会话 2/12；
      隔一次启动改 `=rest` → **同一行**变 12/12、`finishedAt` 落上、会话总数不变；
      记录页 训练天 1/3 → 2/3、连续 1 天 → 2 天

## Seam

`DongKeCore` 的 `SessionRecovery.recover(context:logs:)`（纯函数，不碰 SwiftData）。
App 层只在 `WatchLogInbox` 里装配：有活跃会话走原路径，没有才尝试恢复。
分母与 `WorkoutFlowModel.setCounts` 同一口径（计划组数），不数执行序列。

## Review

**Standards 轴**：无硬违规（500 行门禁、SWIFTFLAGS 测试、§6.33 库路径、App Group 只用本机均已复核）。
两条已采纳的判断题：`AppShellPreview` 不再往 `AppShell` 里堆调试代码（挪进 Preview 文件）；
`SessionRecovery.Record` 改名 `RecoveredSession`，函数 `record` → `recover`。

**Spec 轴**：抓到一个真缺陷——第一版「同一批日志只补一次」，而 Watch 是一条一条发的，
会话会永久停在第一组，症状等于没修。已去掉进程内记忆，改成每次收包按「已到全部」重算并 `upsert`。
另抓到分母口径错：`checkpoint.steps` 含 `addExtraSet` 插入的额外组，数 `.set` 会把额外组算进分母，
ADR-0006 从新入口失守；已改为只数 `setIndex <= 计划组数` 的组。

**为什么第一版端到端是假通过**：样本把 12 条日志一次灌进 outbox，正好绕开逐条到达的真实路径。
见 `.scratch/findings/2026-12-05-watch-session-recovered-once.md`。

**性能**：每条日志一次 `upsert`（内部 `reload()` 全量 fetch）。一节 12 组 = 12 次，可接受；
真机若日志积压到几百条再考虑改增量。
