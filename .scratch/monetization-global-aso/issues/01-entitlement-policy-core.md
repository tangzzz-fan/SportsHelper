# 01: Core 权益模型与免费配额策略

Status: needs-info
Blocked by: spec §8 D3（定价与免费配额确认）

## What to build

在 `DongKeCore/Monetization/` 中建立零第三方依赖、零 StoreKit/SwiftUI 依赖的纯 Foundation 商业化核心逻辑层，并用 Swift Testing 钉死所有边界不变量。

## Seam（TDD 唯一切入点）

- `DongKeCore/Monetization/ProTier.swift`：`ProTier`（`.free` / `.pro(ProSource)`）
- `DongKeCore/Monetization/ProFeature.swift`：`ProFeature`（`unlimitedImport` / `watchSync` / `trainingReceipt` / `autoDeload`）
- `DongKeCore/Monetization/FreeQuotaPolicy.swift`：`FreeUsageSnapshot`、`GateDecision`、`FreeQuotaPolicy.evaluate(feature:tier:usage:)`、`FreeQuotaPolicy.shouldConsumeImport(source:)`
- `DongKeCore/Monetization/ProProductID.swift`：SKU 常量（`app.dongke.pro.yearly` / `.monthly` / `.lifetime`）与年订折扣率计算纯函数
- `DongKeCore/Ports/EntitlementProviding.swift`：解耦 `DongKe/Services/StoreKitService` 与 UI/测试的端口协议
- `DongKeCore/Workout/LocalCounters.swift`：新增 `paywallShown` / `paywallDismissed` / `purchaseSucceeded` / `restoreTapped`

## 验收清单

- [ ] `DongKeCore/Monetization/` 仅 `import Foundation`，严格满足 `ARCHITECTURE.md` §4.1 规则 1
- [ ] `DongKeCoreTests/MonetizationTests.swift` 覆盖：
  - Pro 用户对全部 4 项 `ProFeature` 恒返回 `.allowed(remainingFree: nil)`
  - 免费用户导入第 1、2 次放行且返回正确剩余次数，第 3 次返回 `.requiresPro(.unlimitedImport)`
  - 免费用户 Watch 同步第 1–3 次放行，第 4 次返回 `.requiresPro(.watchSync)`
  - 免费用户回执复制第 1 次放行，第 2 次返回 `.requiresPro(.trainingReceipt)`
  - 免费用户 `autoDeload` 直接返回 `.requiresPro(.autoDeload)`
  - `shouldConsumeImport(source:)` 对 `.generated` / `.manual` 返回 `false`（守住 ADR-0001），仅对 `.ai` / `.pasteJSON` / `.pasteText` 返回 `true`
  - 年订折扣百分比计算对零价/负价/月价异常安全无除零崩溃
- [ ] `xcodegen generate` 后 `DongKeCoreTests` 全绿，单文件 ≤ 500 行

## 边界与易错点

- 不在本票引入 `import StoreKit`，不碰 `DongKe/` 视图与持久化层。
- 免费用户已保存的外来计划（`activePlan`）在日后训练、打卡、查看历史时**绝不触发**配额拦截。
