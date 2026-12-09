# 03: Apple 原生玻璃付费墙与设置页入口

Status: done（2026-12-09，`feat/monetization-global-aso`）
Blocked by: 无（票 02 已落地；稿已于同日确认）

## What to build

打造符合 `DongKe` Apple 原生 Liquid Glass 视觉体系与 App Store Guideline 3.1.2 合规要求的高转化付费墙，并在设置页提供透明的 Pro 状态与订阅管理入口。

## 涉及文件

- `DongKe/Features/Paywall/PaywallSheet.swift`（192 行：骨架、标题语境、四条利益点、加载/失败态）
- `DongKe/Features/Paywall/PaywallSheet+Plans.swift`（169 行：三档卡、徽章、价格）
- `DongKe/Features/Paywall/PaywallSheet+Purchase.swift`（177 行：CTA、试用转续费小字、恢复购买/兑换码/隐私/条款、购买与恢复）
- `DongKe/Features/Paywall/StoreKitViewSupport.swift`（14 行：`offerCodeRedemption` / `manageSubscriptionsSheet` 的视图层包装）
- `DongKe/Features/Settings/ProSettingsCard.swift`（143 行：免费态 / 已购态）
- `DongKe/Services/StoreKitService.swift`（新增 `trialDays` / `numericPrices`；调试钩子 `DK_FAKE_PRODUCTS` / `DK_PRODUCTS_FAIL`）
- `DongKe/DesignSystem/Icons.swift`、`Shared/A11yIdentifiers.swift`、`DongKe/Features/Today/TodayView.swift`（`DK_PREVIEW=paywall`）
- `DongKe/Resources/DongKe.storekit`（试用改 **14 天**，见 Review）

## 验收清单

- [x] 只用 `Theme` / `Typography` / `Icons`：新增文件里字面量 `Image(systemName: "...")` **0** 处、`#` 硬编码色 **0** 处、emoji **0**、紫→粉渐变 **0**
- [x] 3.1.2：价格全部读 `Product.displayPrice`；周期（每年/每月/一次）与试用转续费逐档写明；「恢复购买」用强调色独立可见；隐私政策与使用条款为常量链接（票 07 换正式托管 URL）；商品加载失败给重试、**不出现 `$0` 或空白卡**，CTA 文案变「请先加载价格」且不可点
- [x] `DK_PREVIEW=paywall` 一键截图；另加 `DK_FAKE_PRODUCTS=1`（截图用固定价目）、`DK_PRODUCTS_FAIL=1`（失败态）、`DK_PAYWALL_BOTTOM=1`（大字模式滚到底）
- [x] 默认字号与无障碍大字号（`content_size accessibility-large`）都实机截图核过：默认态一屏内价格与 CTA 同屏；大字态 CTA 改为随内容滚动（固定在底部会把价格挤出屏幕，违反 3.1.2）
- [x] 单文件全部 ≤500 行（最长 192）；`SettingsSheet.swift` 只加一行 `ProSettingsCard()`，非空行 463

## Review（2026-12-09，固定点 `4c8eaa7`，两轴）

**硬违规 1 条（已修）**：稿与实现不同源——`docs/design/2026-12-09-paywall/index.html` 与 brief 仍写「7 天试用」，而实现与 `DongKe.storekit` 已是 14 天。已把稿同步成 14 天，「省 50%」保持动态计算。

**真缺陷 3 处（已修）**：
1. 大字模式法律链接被逐字换行（「恢复/购买」「兑换/码」）——改为按字号切换的两行布局。
2. 大字模式把 CTA 固定在底部，价格被挤出首屏——3.1.2 要求价格与购买按钮同屏。改为无障碍字号下 CTA 随内容滚动。
3. 大字号计划卡内徽章被挤成逐字换行——改为标题/徽章/说明/价格纵向排列，单选圈顶对齐。

**判断题采纳**：`manageSubscriptionsSheet` 从 `StoreKitService` 移到视图层包装（服务层不再 `import UIKit`，去掉 Feature Envy）；`PaywallSheet+Plans` 只留计划相关，购买与法务拆到 `+Purchase`（文件名与内容对齐）；删掉零引用的 `Icons.manageSubscription`；间距归到 4/8/12/16 刻度；关闭按钮补到 44 触点；购买/恢复的提示从滚动区移到 CTA 正上方（提示不再可能滚出屏幕外）。

**判断题不采纳**：计划卡不用 `glassSurface`（它是单选行不是玻璃面板，玻璃留给失败/加载卡与设置页 Pro 卡）；`ProSettingsCard` 与付费墙各有一份恢复购买文案（两个表面话术不同，抽公共层只会变成中转）。

**遗留到票 04 / 07**：`.pending` / `.userCancelled` 目前只有代码分支与文案，真实交互要靠触发器接线后在沙盒里手动走一遍；隐私/条款为占位域名 `dongke.app`，票 07 换正式托管 URL。

## 试用期口径（2026-12-09 由 7 天改为 14 天）

理由见 `.workbuddy/memory/2026-12-09.md`：健身产品的价值要「两个完整训练周」才看得出来；7 天只覆盖一周计划、用户还来不及看到「本周 6/6」与减载提醒的实际效果。代价是首次付费收入推迟一周、试用→付费转化率通常低于 7 天档。观察口径：30 天冷启动窗口内看「试用开始数 / 试用转付费 / 退款率」，试用转付费低于 25% 且样本 ≥200 时回退到 7 天。
