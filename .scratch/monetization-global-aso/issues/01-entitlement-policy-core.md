# 01: Core 权益模型与免费配额策略

Status: done（2026-12-09，`feat/monetization-global-aso`）
Blocked by: 无（spec §8 D1–D7 于 2026-12-09 按推荐口径放行，见 spec §8 末「拍板记录」）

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

- [x] `DongKeCore/Monetization/` 仅 `import Foundation`，严格满足 `ARCHITECTURE.md` §4.1 规则 1
- [x] `DongKeCoreTests/MonetizationPolicyTests.swift` + `ProProductIDTests.swift` 覆盖：
  - Pro 用户对全部 4 项 `ProFeature` 恒返回 `.allowed(remainingFree: nil)`
  - 免费用户导入第 1、2 次放行且返回正确剩余次数，第 3 次返回 `.requiresPro(.unlimitedImport)`
  - 免费用户 Watch 同步第 1–3 次放行，第 4 次返回 `.requiresPro(.watchSync)`
  - 免费用户回执复制第 1 次放行，第 2 次返回 `.requiresPro(.trainingReceipt)`
  - 免费用户 `autoDeload` 直接返回 `.requiresPro(.autoDeload)`
  - `shouldConsumeImport(source:)` 对 `.generated` / `.manual` 返回 `false`（守住 ADR-0001），仅对 `.ai` / `.pasteJSON` / `.pasteText` 返回 `true`
  - 年订折扣百分比计算对零价/负价/`infinity` 鲁棒，且「不划算/同价」返回 `nil` 而非 0 或负数
- [x] `xcodegen generate` 后 `DongKeCoreTests` 全绿（**1061 条 / 112 套**，基线 1051 / 110），单文件 ≤ 500 行（最大 `FreeQuotaPolicy.swift` 68 行含空行）
- [x] `DongKeWatch` generic watchOS 编译通过（Core 是双平台共享源码）

## 边界与易错点

- 不在本票引入 `import StoreKit`，不碰 `DongKe/` 视图与持久化层。
- 免费用户已保存的外来计划（`activePlan`）在日后训练、打卡、查看历史时**绝不触发**配额拦截。
- `GateDecision` 的第二态在 spec §3.1 写作 `.paywall(reason:)`、§3.2 契约写作 `.requiresPro(ProFeature)`，实现按 §3.2，spec 已同步修正。
- `remainingFree` 表示**本次放行后仍可用次数**（已含本次），调用侧不要在放行前再扣减，否则第 1 次就会算成用掉 2 次。

## Review（2026-12-09，固定点 `9be6df2`，Standards + Spec 两轴）

**硬违规 1 条（程序性，已消解）**：spec §8 原文「未决清单 — 拍板前不写业务代码」，本票在 D1–D7 无逐条确认的情况下开工。处理：Tango 当日指令「开始做 1.2.0 的票」按 spec §8 推荐值放行并写入 §8「拍板记录」，若配额要改，`maxFree*` 三个常量 + 对应单测一起改，不牵动接线。

**真缺陷 2 处（已修 + 补测）**：
1. 配额计数未夹紧：`FreeUsageSnapshot(importCount: -1)` 曾算出 `remainingFree 3`，超出上限——计数器被写坏即可放大免费额度。改为 `max(0, limit - max(0, used))`，加 `freeQuotaClampsCorruptUsage`。
2. `shouldConsumeImport` 曾直接返回 `PlanSource.isMachineWritten`：该 flag 同时承担 ADR-0003「对外来计划不主动给建议」的门，配额判定与建议门耦合，任一侧改口径会互相误伤。改为对三个机器写来源显式 `switch`，单测钉死。

**判断题采纳**：删 `ProTier.isPro`（全仓无引用）、`ProFeature` 去掉无消费方的 `String` rawValue、折扣率加 `isFinite` 护栏（`monthlyPrice: .infinity` 曾算出 100%）；测试按职责拆成 `MonetizationPolicyTests` / `ProProductIDTests`（曾一文件五职责）。
**判断题不采纳**：`ProProductID` 内同时放 SKU 与折扣算术——两者都只服务付费墙商品卡片，拆开反而制造远距离跳转；等票 03 出现第二个消费方再拆。
**推迟**：spec §3.1 列的 `PaywallCopy.swift` 本票未做，它只服务付费墙文案，随票 03 落地。
