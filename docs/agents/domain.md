# Domain Docs

探索代码库之前，按这个顺序读领域文档。

## 先读这些

- **`GLOSSARY.md`**（仓库根）：领域词的唯一定义。写票名、测试名、重构提案时必须用它里面的说法，
  不许换成它明确避开的同义词。
- **`docs/adr/`**：动到某个领域前读相关 ADR。0001–0007 是硬约束，不是建议。
- **`docs/SPEC.md` + `docs/FROZEN-BASELINE.md`**：冲突时以这两份为准；`PRD` / `ARCHITECTURE` / `UIUX`
  只是存档依据。
- **`docs/FLOW.md`**：主流程的唯一维护点。改入口或保存时机要同步改它。
- **`docs/specs/BACKLOG.md`**：每个决策的证据，以及「试过又撤回」的方案。别重复踩。

文件不存在就静默继续，不要提议先建一份。

## 布局：single-context

```
/
├── GLOSSARY.md
├── docs/adr/0001…0007
├── docs/specs/            spec 与决策证据
├── .scratch/<feature>/    本机 spec / tickets
└── DongKeCore/ DongKe/ DongKeWatch/
```

## 与 ADR 冲突时

不要默默覆盖。在输出里显式写：

> _与 ADR-0004（计划只因用户点的「采纳」而变）冲突，但值得重开，因为…_

领域词不够用时，说明要么在发明项目不用的语言（重新想），要么是真缺口（记进 GLOSSARY 待办，
走 `domain-modeling`）。本项目的等价物是 `GLOSSARY.md`，不是另建一份。
