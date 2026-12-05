# 02 — W1.3 休息倒计时环形进度

Status: ready-for-human
Blocked by: —
Type: feature
Spec: `docs/specs/IWATCH.md` §4、§13；设计稿为本轮 open-design 线框（方案 A，已确认）

## 为什么有这张票

`IWATCH.md` §13 交付清单写「倒计时环形进度显示」，实际一直是文本倒计时；
tickets 里挂着「补环 / 改清单，别两边都拖着」。本轮补环。

## 设计决定（已确认）

**方案 A · 满屏环**：环贴着屏幕边缘，秒数在环内，两个按钮压在环底部并用黑底胶囊把环断开。

- 环表示**剩余休息时间**，从 12 点顺时针、随剩余递减。不做「整节完成度」——
  那会把「还剩 3 组」和「还剩 90 秒」混在一根环上。
- 弧 = 剩余 / 整段；整段随「+15 秒」一起变长（`extend` 已经把 `totalSeconds` 加了），
  所以加时是往回长一截，不会顶到满圈。
- 最后 10 秒转暖橙（`#FF9F0A`），不闪烁。轨道与按钮描边同时跟色，避免「橙环配绿按钮」。
- 顶部两行：动作名 / 「第 N 组，共 M 组」。**必须两行**——12 点方向的可用弦宽只有约
  0.6 个直径，一行放「俯卧撑 · 第 1 组，共 3 组」会压到弧上。

## 交付

- [x] `RestTimerStateMachine.progress(_:now:)`（Core，纯函数，0…1，整段为 0 时返回 0）
- [x] `WatchWorkoutSession.restProgress` / `isFinalStretch`
- [x] `WatchRestView` 重写：GeometryReader 取边长，直径减两倍线宽（否则左右被切）
- [x] `WatchTheme.warning`
- [x] `DongKeWatch` 的 `LD_RUNPATH_SEARCH_PATHS` 补 `@executable_path/Frameworks`

## 验收

- [x] 单测 `RestProgressTests` 7 条：半圈 / 整圈 / 走完 / 空闲 / 加时 / 暂停 / 除零
- [x] 全量 `DongKeCoreTests` 1025 条 / 108 套全绿
- [x] 46mm 模拟器实跑：环完整不切边、两行标题在环内、按钮为完整胶囊、数字居中
- [x] 最后 10 秒：环与数字转暖橙，轨道与按钮描边同色（00:06 截图）
- [x] 42mm 模拟器实跑：全部元素不截断、不贴边
- [ ] 真机（Apple Watch 实体）走查：抬腕一眼可读性、触觉时机、锁屏回来按绝对时间重算

## 与原文的偏差

- **「休息结束」这一帧没有实现**：`WatchWorkoutView` 在 `isResting` 变 false 时立刻切回
  动作页，`.finished` 状态不可见。设计稿里那一帧是设想，实际只有触觉（`playHaptic`）。
  要做成可读的一帧，得让休息页在结束后停留 ~1 秒，属于体验改动的另一票。
- **整页没有合成一个无障碍元素**：秒数是独立元素（`休息剩余` + 值），两个按钮必须可聚焦。
  `IWATCH.md` §4 写的「整页合并」与「两个按钮可点」冲突，按可用性取后者。

## Review

**Standards**：`WatchRestView` 90 行，其余文件均未超限；环的几何全部由 `GeometryReader`
派生，不写死设备尺寸；颜色只进 `WatchTheme`，不散落字面量。

**Spec**：设计稿的四个状态实现了三个，第四个（休息结束）记录在「与原文的偏差」里，
不假装做了。

**运行时验证才是这次的验收**：编译通过但启动即崩（rpath），以及环被切边（直径没减线宽），
两个都只在装进模拟器后才暴露。见
`.scratch/findings/2026-12-05-watch-app-rpath-and-stale-blockers.md`。
