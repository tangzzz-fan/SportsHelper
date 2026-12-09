# 02: 原生 StoreKit 2 服务与本地沙盒配置

Status: done（2026-12-09，`feat/monetization-global-aso`）
Blocked by: 无（票 01 已落地）

## What to build

在 `DongKe/Services/` 中实现零第三方依赖的原生 Apple `StoreKit 2` 交易与权益管理服务，以及本地免费配额持久化（Keychain 防清空绕过），并在 `DongKeApp` 完成依赖注入。

## 涉及文件

- `DongKe/Services/StoreKitService.swift`（`@MainActor @Observable`，全仓唯一生产代码 `import StoreKit`，无 `SwiftUI` / `SwiftData`）
- `DongKe/Services/FreeUsageStore.swift`（账本读写，Keychain 账号 `dongke.quota.ledger`）
- `DongKeCore/Monetization/EntitlementEvaluator.swift`（交易快照 → `ProTier`，可注入 `now`）
- `DongKeCore/Monetization/FreeQuotaLedger.swift`（三个计数 + 最近十节会话去重，`Codable`）
- `DongKe/Resources/DongKe.storekit`（StoreKit 配置 v6.3：年 / 月 / 终身，年订含 14 天免费试用）
- `DongKe/App/DongKeApp.swift`（注入两个服务，启动时 `activate()`）
- `project.yml`（scheme 的 `run.storeKitConfiguration`；`DongKe.storekit` 不进包，只给 Run 用）
- `DongKeAppTests/`（宿主单测，见 Review）

## 验收清单

- [x] 启动读 `Transaction.currentEntitlements`，识别有效订阅与终身买断；`revocationDate != nil` 回落 `.free`——`EntitlementEvaluatorTests` 7 条 + 沙盒「退款回落免费」
- [x] 后台监听 `Transaction.updates`，续费 / 家庭共享 / Ask to Buy 后刷新 `tier` 并 `finish()`——沙盒用例实测购买与退款都在 0.2 秒内反映
- [x] `purchase(_:)` 处理 `.success` / `.userCancelled` / `.pending`；`restore()` 走 `AppStore.sync()`——`.success` 由沙盒用例覆盖；`.pending` / `.userCancelled` 只有代码分支，无自动化（沙盒里造不出真实取消）
- [x] `#if DEBUG` 三个开关都接上：`DK_FORCE_PRO=1` / `DK_FORCE_FREE=1`（`StoreKitService.init`）、`DK_RESET_QUOTA=1`（`FreeUsageStore.init`）
- [x] `DataResetService.clearAll` 后 Pro 权益不受影响、免费额度不被重置——`DataResetKeepsEntitlementTests` 真调 `clearAll`
- [x] 本地沙盒实测：买年订 → 生效 → 退款 → 回落免费 → 恢复购买 → 终身买断覆盖

## 边界与易错点

- **严禁引入 RevenueCat 或任何第三方包。**
- `StoreKitService` 满足 Swift 6 严格并发：`@MainActor @Observable`，`Transaction.updates` 任务持在单例上活满进程（票面允许）。
- `Services/` 禁 `import SwiftUI`，已核（0 处）。
- `DongKe.storekit` **不进 App 包**：`project.yml` 里对它 `buildPhase: none`，否则把本地调试价格随包发出去。

## Review（2026-12-09，固定点 `bd3772b`，Standards + Spec 两轴）

**两处门禁冲突（已补文档，不是绕过）**

1. 新增 `DongKeAppTests`（宿主单测）与 `AGENTS.md` §1「验收只有一档 `DongKeCoreTests`」冲突。理由：StoreKit 本地沙盒必须有真实 App 宿主才起得来，纯 Core 测试包跑不了；票面第 6 条验收否则只能靠人点。处理：`AGENTS.md` §1 写明这是唯一例外、只放「没有 App 宿主跑不起来」的验收（现 8 条 / 1 秒内），UI 自动化仍然不做。
2. `FROZEN-BASELINE.md` §2 原写「社交/**支付**本期不做」。处理：补**决策 16**（StoreKit 2 + 三条免费额度 + 海外先发），并从 §2 摘掉「支付」，注明解冻来由。不改这条等于 1.2.0 整条分支越线。

**两轴抓出的真缺陷（已修）**

1. `DK_FORCE_PRO/FREE` 下 `activate()` 提前返回，`loadProducts()` 从不执行 → 截图里的付费墙没有价格。改成强制态仍加载商品。
2. `refreshEntitlements` 对 `.unverified` 静默 `continue`，权益降级无痕迹；补 error 日志（与 `updates` 分支对齐）。
3. 购买成功立刻 `refresh`，而 `currentEntitlements` 有几秒传播延迟，会把刚解锁的用户打回 `.free`。改成**先按已购档位抬上去**，1 秒后再按现货账纠正。
4. `FreeUsageStore.persist` 用 `try?` 吞掉 Keychain 写失败：写失败=每次启动额度归零。改成打 error 日志。
5. `EntitlementEvaluator` 硬编码两个订阅 SKU；改为 `ProProductID.plan(for:)` 单一来源。

**判断题不采纳**：`FreeUsageStore` 像 Middle Man（它负责持久化，策略在 Core，职责本来就该薄）；`FreeQuotaLedger` 十节会话窗口外重放旧 id 会重复计次（同一节训练不会在十节之后重连，用无限集合换这点精度不值）；账本解码失败回落空账（坏数据只能重建，重建时归零是可预期的最坏情况）。

**票 01 契约返工**：`EntitlementProviding` 由 `Sendable` 改为 `@MainActor AnyObject`——`@MainActor` 的 `StoreKitService` 无法满足非隔离协议，这是 Swift 6 硬约束，不是风格选择。

**本票未做（转票 03 / 08）**：付费墙 UI（`.pending` / `.userCancelled` 的真实交互要靠它触发）；Xcode Transaction Manager 手点走查（等价路径已由 `StoreKitTest` 覆盖，手点作为提审前复验列入票 08）。
