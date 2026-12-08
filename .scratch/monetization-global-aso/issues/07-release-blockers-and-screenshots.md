# 07: 上架阻断清理、双语合规页与商品图重出

Status: needs-info
Blocked by: 03, 04, 06, spec §8 D4/D6/D7

## What to build

一次性清零 `docs/APPSTORE.md` §7 与 `docs/RELEASE.md` 遗留的全部工程与素材阻断项，更新双语隐私/支持/条款静态页与自动化商品图管线。

## 涉及文件

- **已知 UI 与演示数据缺陷修复**：
  - `DongKe/Features/Plan/PlanView.swift`：修复底部浮动 `TabIsland` 压住 AI 输入框及「动作库 / 导入计划 / 调整」按钮的布局问题（`contentMargins` 或底部留白校验）
  - `DongKe/App/DongKeApp.swift` & `DongKe/Features/Shell/AppShell.swift`：为 `DK_SEED_SESSION=1` 补充对应 `SetLogEntity` 演示日志，并新增英文 `demoSeed`（支持 `en-US` 模拟器抓图），彻底消除 `05-记录.png` 顶部「本周有效组 0」的穿帮
  - `DongKe/Features/Settings/HealthNoticeView.swift`：对齐最终决定的 AI 接口口径（纯 BYOK 时与 `AISettingsCard`、`APPSTORE.md` 三处完全一致）
- **合规静态页（Guideline 3.1.2 必过）**：
  - `docs/appstore/privacy.html` & `docs/appstore/support.html`：替换占位联系邮箱与主体名，补充自动续费订阅说明、管理与退订步骤
  - `docs/appstore/privacy-en.html`、`docs/appstore/support-en.html`、`docs/appstore/terms-en.html`（及中文条款页，无外部 CDN/统计依赖，纯静态可直接丢 Cloudflare Pages / GitHub Pages）
- **商品图与提审文档同步**：
  - `.scratch/appstore/tools/compose.py`：升级支持 `--lang zh|en`，按 spec §5.2 产出中英双语各 5 张高转化图（含 Watch 卖点图，1206×2622 必需档 + 1320×2868 大屏档，RGB 无 alpha，单张 ≤ 8 MB）
  - `docs/APPSTORE.md`：更新版本号 `1.2.0`、动作数 `50 → 58`、双语 ASO 标题/副标题/关键词/描述、年龄分级（内购=是）、审核备注（补齐 StoreKit 2 沙盒验证步骤与 Watch 验证说明）
  - `project.yml`：升级 `MARKETING_VERSION: "1.2.0"`、`CURRENT_PROJECT_VERSION: "3"` 并执行 `xcodegen generate`

## 验收清单

- [ ] 模拟器抓出中英双语全部商品图，`PlanView` 无底部遮挡、`HistoryView` 有效组数字与训练天完全自洽
- [ ] 检查输出 PNG 均为 `RGB`（无 alpha）、精确像素 `1206×2622` 与 `1320×2868`、单张 ≤ 8 MB
- [ ] 全量扫描 `docs/APPSTORE.md` 与商品图文案：**0 处 `iWatch`、0 处关键词栏第三方商标词**
- [ ] `DongKe/Resources/ai-defaults.json` 确认 `apiKey` 为空（按 D4 决策），ipa 解包检查无明文密钥泄露

## 边界与易错点

- `compose.py` 当前写死中文字体 `Hiragino Sans GB.ttc`，生成英文图时需切换为 SF Pro / Helvetica Neue 并调整行距与字距，避免英文字符过宽或发虚。
- 记得保留 2026 Apple 分档要求：必需传 `1206×2622`（Dynamic Island medium），不要误传 `1320×2868` 到 medium 槽。
