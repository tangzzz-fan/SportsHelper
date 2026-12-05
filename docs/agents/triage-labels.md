# Triage Labels

五类规范角色。本仓库用 label 串与角色同名，写在每票文件的 `Status:` 行。

| 角色 | 本仓库的串 | 含义 |
|---|---|---|
| `needs-triage` | `needs-triage` | 还没评估，别开工 |
| `needs-info` | `needs-info` | 缺信息，等答复 |
| `ready-for-agent` | `ready-for-agent` | 规格齐备，agent 可独立开工 |
| `ready-for-human` | `ready-for-human` | 需要人来做（真机、证书、设计确认） |
| `wontfix` | `wontfix` | 不做 |

另外两个本仓库自用的过程态：

| 串 | 含义 |
|---|---|
| `in_progress` | 已被某个会话认领，别人不要动 |
| `resolved` | 已收尾（含 `## Review`） |

`resolved` 不是 triage 角色，只是本项目对「票做完了」的记法；skill 说「关闭 / close」时改这个。

## 项目特有的阻塞类型

iWatch 这一片的大量票是「代码完成、真机待验」。这类票**不许**标 `resolved`，
标 `ready-for-human` 并在正文写清缺哪一项前置（证书 / capability / 配对设备）。
