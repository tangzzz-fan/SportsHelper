# Issue tracker: 本机 Markdown

本仓库的问题与规格作为 markdown 文件落在 `.scratch/`。没有 GitHub Issue 队列，
`gh issue` 不要用。

## 约定

- 一个特性一个目录：`.scratch/<feature-slug>/`
- spec：`.scratch/<feature-slug>/spec.md`
- ticket：一票一文件，`.scratch/<feature-slug>/issues/NN-<slug>.md`，从 `01` 编号，**不要**写成单个合并文件
- 每票顶部一行 `Status:` 记状态，取值见 `triage-labels.md`
- 每票顶部一行 `Blocked by: NN, NN`；列出的票全部 `resolved` 才算解除阻塞
- 讨论历史追加在文件末尾 `## Comments` 下
- 每票收尾追加 `## Review`，放 `code-review` 的两轴结论

## 历史遗留（grandfathered，不按新规拆分）

`.scratch/iwatch-tickets/` 下的 `TICKETS.md` + `PHASE2-PROGRESS.md` 是 2026-11 的合并式记录，
仍作为 iWatch 的**权威验收口径**保留，不回写成 per-ticket 文件。
新的 iWatch 票写在 `.scratch/iwatch-tickets/issues/NN-*.md`，并在 `TICKETS.md` 顶部表里加一行指针。
理由：合并文件里每票的「落地说明 / 已知偏差 / 阻塞原因」是逐次追加出来的，拆分会丢时序。

## 当 skill 说「发布到 issue tracker」

在 `.scratch/<feature-slug>/` 下新建文件（必要时建目录）。

## 当 skill 说「取出对应 ticket」

读传入的路径。用户通常直接给路径或票号。

## 状态与前沿

- **可开工的票** = 目录里 `Status` 非 `resolved`、`Blocked by` 已全解、且未被人认领的票；编号小的先做。
- **认领**：开工前把 `Status:` 改成 `in_progress` 再动手。
- **解决**：追加 `## Review`，`Status:` 改 `resolved`，并在 `.scratch/<feature-slug>/PROGRESS.md` 顶表加一行。
