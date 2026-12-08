# 03: Apple 原生玻璃付费墙与设置页入口

Status: needs-info
Blocked by: 02

## What to build

打造符合 `DongKe` Apple 原生 Liquid Glass 视觉体系与 App Store Guideline 3.1.2 合规要求的高转化付费墙，并在设置页提供透明的 Pro 状态与订阅管理入口。

## 涉及文件

- `DongKe/Features/Paywall/PaywallSheet.swift`（主框架：场景化顶部标题、3–4 条核心 Pro 利益点、状态反馈、关闭按钮）
- `DongKe/Features/Paywall/PaywallSheet+Plans.swift`（年订主推卡 + 7 天试用标签 / 月订锚点卡 / 终身早鸟卡、主 CTA、恢复购买、兑换码 `offerCodeRedemption`、3.1.2 续费披露与隐私/条款外链）
- `DongKe/Features/Settings/SettingsSheet.swift`（顶部插入 `ProCard`：免费态展示「升级 DongKe Pro」与恢复购买；Pro 态展示方案来源与 `AppStore.showManageSubscriptions`）
- `DongKe/DesignSystem/Icons.swift`（补充所需 SF Symbol 常量，如 `pro` / `watch` / `restore` / `sparkles`——视图内禁字面量 `Image(systemName:)`）
- `Shared/A11yIdentifiers.swift`（新增 `A11y.Paywall.*` 与 `A11y.Settings.proCard`）

## 验收清单

- [ ] 视觉严格遵守 `FROZEN-BASELINE.md` §3：使用 `Theme` / `Typography` / `GlassSurface` / `Icons`，深青绿主色，**0 紫→粉渐变、0 emoji、0 硬编码 hex、0 字面量 `Image(systemName:)`**
- [ ] 严格满足 App Store Guideline 3.1.2：
  - 所有价格动态取自 `Product.displayPrice`，明确展示计费周期与免费试用转续费规则
  - 清晰可点的「恢复购买」按钮（无需登录、不藏在角落）
  - 隐私政策与使用条款链接可直接打开（先配置常量，票 07 替换为正式托管 URL）
  - 商品加载失败时展示友好重试态，绝不出现空白卡或价格 `$0`
- [ ] 支持 `#if DEBUG` 钩子 `DK_PREVIEW=paywall` 方便模拟器一键截屏走查（默认字号 + 大字模式均无截断）
- [ ] 单文件不含空行均 ≤ 500 行（特别注意 `SettingsSheet.swift` 现已 490 行，新增 `ProCard` **必须拆成独立子视图文件** `DongKe/Features/Settings/ProSettingsCard.swift`！）

## 边界与易错点

- **`SettingsSheet.swift` 当前已有 490 行**，直接往里塞代码一定会撞 500 行门禁！务必拆独立文件 `ProSettingsCard.swift`。
- `AppShell` 已占用唯一的 `fullScreenCover`（`HANDOFF.md` §6.7）；`PaywallSheet` 一律以 `.sheet` 从具体触发页弹出，绝不在 `AppShell` 上叠第二个 `fullScreenCover`。
