# 动刻商业化、双语出海与 ASO 改造

把 `DongKe` 从「免费纯中文单机工具」升级为「零第三方依赖原生 StoreKit 2 订阅 + 中英双语出海 + 高转化 ASO」的商业闭环版本（1.2.0），并沉淀可复用的 `IndieIOSKit` 底座。

- **Spec**：`docs/specs/2026-12-08-monetization-global-aso.md`
- **分支**：`feat/monetization-global-aso`
- **必须遵守的红线**：`docs/FROZEN-BASELINE.md`、`docs/adr/0001..0007`、`AGENTS.md` §1 & §3 & §5

## 票与依赖（DAG）

```
M1｜StoreKit 2 原生变现闭环
01 Core 权益与配额策略 ──> 02 StoreKit 2 服务与沙盒 ──┬──> 03 原生付费墙与设置入口 ──┐
                                                      └──> 04 业务门禁接线与漏斗计数 ─┼──┐
                                                                                      │  │
M2｜中英双语出海（可与 M1 并行）                                                      │  │
05 Core / 58 动作库英文层与英文播报 ──> 06 iOS/Watch UI 与 InfoPlist 本地化 ──────────┼──┤
                                                                                      ▼  ▼
M3｜清障、双语 ASO 与冷启动
                                                    07 阻断项清理、合规页与双语商品图 ──> 08 ASC 配置、真机验与提审（人）
                                                                                          └──> 09 抽离 IndieIOSKit 与 30 天冷启动复盘
```

## 进度总表

| 票 | 标题 | 阶段 | 状态 | 阻塞依赖 | 关键 Seam / 交付物 |
| :---: | :--- | :---: | :---: | :--- | :--- |
| [01](issues/01-entitlement-policy-core.md) | Core 权益模型与免费配额策略 | M1 | `done` | — | `DongKeCore/Monetization/` + `MonetizationPolicyTests` / `ProProductIDTests` |
| [02](issues/02-storekit2-service-and-sandbox.md) | 原生 StoreKit 2 服务与本地沙盒配置 | M1 | `done` | — | `StoreKitService` / `FreeUsageStore` / `DongKe.storekit` / `DongKeAppTests` |
| [03](issues/03-paywall-ui-and-settings-entry.md) | Apple 原生玻璃付费墙与设置页入口 | M1 | `done` | — | `PaywallSheet`(+Plans/+Purchase) / `ProSettingsCard` / 5 屏截图 |
| [04](issues/04-feature-gating-import-watch-receipt.md) | 导入、Watch 同步、回执与减载门禁接线 | M1 | `done` | 01, 02, 03 | `WatchSyncGate` / `PaywallGate` / `PaywallGateModifier` / `WatchProRequiredView` |
| [05](issues/05-localization-core-and-catalog-en.md) | Core 与 58 动作库英文层、英文解析与播报 | M2 | `needs-info` | 等待 spec §8 D2 拍板 | `ExerciseCatalogEN` / `PlanImportService` / 英文 TTS |
| [06](issues/06-localization-ui-watch-and-plist.md) | iOS / Watch UI 与 InfoPlist 双语 String Catalog | M2 | `needs-info` | 05 | `Localizable.xcstrings` / `InfoPlist.xcstrings` |
| [07](issues/07-release-blockers-and-screenshots.md) | 上架阻断清理、双语合规页与商品图重出 | M3 | `needs-info` | 03, 04, 06, D4/D6/D7 | `docs/appstore/` / `PlanView` 布局修复 / `compose.py` 双语图 |
| [08](issues/08-appstore-connect-and-aso-launch.md) | ASC 后台配置、真机验收与 1.2.0 提审 | M3 | `ready-for-human` | 07, D1/D6 | ASC SKU / 15% 小企业 / 托管 URL / 真机 Watch+IAP 验 |
| [09](issues/09-indieioskit-extraction-and-30d-gate.md) | 抽离 IndieIOSKit 底座与 30 天冷启动验收 | M3 | `needs-info` | 08 | `IndieIOSKit` 模板沉淀 + Reddit/小红书冷启动 + 30 天止损线 |

## 为什么这样切票

- **01 是整个商业化的纯逻辑 Seam**：先把 `FreeQuotaPolicy` 在 `DongKeCore` 里用 TDD 钉死，不碰 StoreKit 沙盒和 UI，两秒跑完全部边界用例。
- **02 与 03/04 分离**：`StoreKitService` 属于系统能力层（遵循 `Services/` 禁 import SwiftUI 门禁），单独通过 `.storekit` 沙盒验证后，UI 与业务门禁再接上来。
- **05 必须先于 06**：如果只翻 View 不改 `PlanImportService.renamed(_:)` 和 `ExerciseLibrary`，英文用户粘贴 `Squat 4x12` 仍会看到中文「深蹲」。
- **08 显式标 `ready-for-human`**：ASC 建商品、小企业计划、实体 Apple Watch 配对与真实沙盒购买、网页域名托管均需账号持有人实操，不混入 agent 编码票。
