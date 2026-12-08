# 02: 原生 StoreKit 2 服务与本地沙盒配置

Status: needs-info
Blocked by: 01

## What to build

在 `DongKe/Services/` 中实现零第三方依赖的原生 Apple `StoreKit 2` 交易与权益管理服务，以及本地免费配额持久化（Keychain 防清空绕过），并在 `DongKeApp` 完成依赖注入。

## 涉及文件

- `DongKe/Services/StoreKitService.swift`（`@MainActor @Observable`，全仓唯一 `import StoreKit` 处，禁 `import SwiftUI` / `SwiftData`）
- `DongKe/Services/FreeUsageStore.swift`（免费导入/Watch 同步/回执计数读写，基于 `KeychainService` 存 `dongke.quota.*` + 同一 `sessionId` 防重复扣次）
- `DongKe/Resources/DongKe.storekit`（Xcode StoreKit Configuration File，预置 `yearly` / `monthly` / `lifetime` 与 7 天 Introductory Offer）
- `DongKe/App/DongKeApp.swift`（装配 `StoreKitService` 与 `FreeUsageStore` 注入环境，启动时挂起 `Transaction.updates` 监听与 `refreshEntitlements()`）
- `project.yml`（将 `DongKe.storekit` 接入 scheme 的调试配置，保持零 SPM 外部依赖）

## 验收清单

- [ ] 启动时自动读取 `Transaction.currentEntitlements`，正确识别有效自动续费订阅与终身买断（含撤销 `revocationDate != nil` 回落 `.free`）
- [ ] 后台持续监听 `Transaction.updates`，处理续费、家庭共享变更、Ask to Buy 批准后实时刷新 `tier` 并调用 `transaction.finish()`
- [ ] 完整实现 `purchase(_:)`（处理 `.success` / `.userCancelled` / `.pending`）与 `restore()`（`AppStore.sync()`）
- [ ] 支持 `#if DEBUG` 调试环境变量：`DK_FORCE_PRO=1`、`DK_FORCE_FREE=1`、`DK_RESET_QUOTA=1`
- [ ] 验证 `DataResetService.clearAll` 清空训练数据后：**Pro 权益不受影响**，且免费体验已用次数不会被重置白嫖
- [ ] 在 Xcode StoreKit Transaction Manager 本地沙盒实测：购买年订（含试用）→ 生效 → 退款/撤销 → 回落免费 → 恢复购买 → 终身买断覆盖

## 边界与易错点

- **严禁引入 RevenueCat 或任何第三方包**。
- `StoreKitService` 必须满足 Swift 6 严格并发检查（`SWIFT_STRICT_CONCURRENCY: complete`），`Transaction.updates` 任务在 `deinit` 取消或持于应用生命周期单例。
- 记得 `Services/` 禁 `import SwiftUI`（门禁检查项）。
