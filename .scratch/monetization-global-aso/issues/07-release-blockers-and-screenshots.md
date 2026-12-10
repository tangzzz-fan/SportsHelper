# 07: 上架阻断清理、双语合规页与商品图重出

Status: done（2026-12-10；托管 URL 与 ASC 填表在票 08）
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

## 验收清单（2026-12-10 全部通过）

- [x] 中英双语商品图各 5 张 × 2 尺寸 = **20 张**，源图用 iPhone 18 Pro 模拟器
      （1206×2622，正好是必需档）。`HistoryView` 三个数自洽：3 有效组 / 2 训练天 / 1 day
- [x] 输出 PNG 全部 `RGB` 无 alpha、精确 `1206×2622` 与 `1320×2868`、最大 1.21 MB（≤ 8 MB）
- [x] `docs/APPSTORE.md` 与商品图文案：**0 处 `iWatch`**；关键词栏无第三方商标词
      （描述正文里「ChatGPT / Claude」是场景叙述，不占关键词位，保留）
- [x] `DongKe/Resources/ai-defaults.json` 的 `apiKey` 是空串（D4）

## 交付物与关键决定（2026-12-10）

| 项 | 位置 |
|---|---|
| 双语合规页 6 页 + 共用样式 | `docs/appstore/{privacy,support,terms}{,-en}.html` + `style.css` |
| 联系邮箱 / 主体 | `1139658353@qq.com` / `动刻 DongKe`（ASC 版权栏另填真实姓名） |
| 商品图管线 | `.scratch/appstore/tools/compose.py --lang zh|en|all`，源图在 `assets/{zh,en}/` |
| 商品图成品 | `assets/marketing{,-en}/{1206x2622,1320x2868}/` |
| 版本号 | `project.yml` → `MARKETING_VERSION 1.2.0` / `CURRENT_PROJECT_VERSION 3` |
| 商店文本 | `docs/APPSTORE.md` §2.6 更新说明 1.2.0、§2.7 内购、§2.8 英文店面 |

四个决定：

1. **商品图不截计划页**：内容比一屏长时（剂量卡）中间态会滚到浮动标签栏下方，
   属正常滚动，但截图里像被压。改用今日 / 训练 / 动作详情 / 总结 / 记录五页。
   动作详情比动作库列表更有料（图示 + 要点 + 常见错误 + 降阶）。
2. **截图先清空数据再按目标语言播种**：`demoSeed` 与 `DK_SEED_SESSION` 的标题都是
   播种那一刻的语言。英文界面用过一次存档后切中文，会看到英文标题（语言快照）。
   商品图必须 `uninstall → install → 目标语言启动 → seed`。
3. **`PlanLocalization` 只做单向**（英文界面把中文名换成英文）。反向不做：
   中文用户导入的英文计划名保持原样，不替用户改写输入。
4. **中文页也抽了公共 CSS**：六页共用 `style.css`，改配色只改一处。

## 顺带修掉的中英混排（票 06 的漏网，走查发现）

- 今日页提醒条：`ReminderHealth.message/actionTitle` 是 Core 硬编码中文
- 动作库标签与肌群：`tagText` / `primaryMuscleText` 没有语言参数
- 语音输入：`VoiceInputCopy` 整张表 + `VoiceInputFailure.message` + `capHint`
- 记录页周亮点：`WeekHighlights.headline/names`
- 设置页负重架：`LoadRack.title/detail`
- 记录页「连续」显示 `1 days` → `AppLanguage.streakDays`（1 day / 3 days）

以上都补了英文并进 `LocalizationCoreTests.coreDisplayCopyHasNoHanInEnglish`。

## 边界与易错点

- `compose.py` 当前写死中文字体 `Hiragino Sans GB.ttc`，生成英文图时需切换为 SF Pro / Helvetica Neue 并调整行距与字距，避免英文字符过宽或发虚。
- 记得保留 2026 Apple 分档要求：必需传 `1206×2622`（Dynamic Island medium），不要误传 `1320×2868` 到 medium 槽。

## 补：上传后被打回的两条图标错误（2026-12-10 晚）

首次上传 1.2.0 (build 3) 被校验拒，两条都指向 `app.dongke.ios.watchkitapp`：

```
Missing Info.plist value. A value for the Info.plist key 'CFBundleIconName' is missing…
Missing Icons. No icons found for watch application 'DongKe.app/Watch/DongKeWatch.app'.
```

根因是 `DongKeWatch` 一直没有 asset catalog，也没有 `ASSETCATALOG_COMPILER_APPICON_NAME`。
已补 `DongKeWatch/Resources/Assets.xcassets`（单尺寸 1024，`platform: watchos`），
图标由 `scripts/gen-watch-icon.py` 从 iOS 版派生并留出圆形安全区。

`build 3` 已在 ASC 登记（哪怕处理失败），重传必须换号，因此 `CURRENT_PROJECT_VERSION` 升到 **4**。
取证方式与 Apple 自家 Watch App 的对照见 `docs/HANDOFF.md` §6.44 / §6.45。
