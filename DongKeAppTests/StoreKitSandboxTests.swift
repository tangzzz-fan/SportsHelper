import Foundation
import StoreKit
import StoreKitTest
import Testing

@testable import DongKe
import DongKeCore

@MainActor
@Suite(.serialized)
struct StoreKitSandboxTests {
    private func makeSession() throws -> SKTestSession {
        let session = try SKTestSession(configurationFileNamed: "DongKe")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs = true
        return session
    }

    private func waitFor(
        timeout: TimeInterval = 15,
        _ condition: @escaping () async -> Bool
    ) async throws {
        let deadline = Date().addingTimeInterval(timeout)
        while await condition() == false {
            guard Date() < deadline else {
                Issue.record("等待超时：条件在 \(timeout) 秒内没有成立")
                return
            }
            try await Task.sleep(nanoseconds: 50_000_000)
        }
    }

    @Test("本地沙盒：三个商品都能加载，价格来自配置")
    func loadsConfiguredProducts() async throws {
        _ = try makeSession()
        let service = StoreKitService()
        await service.loadProducts()
        #expect(service.displayPrices.count == 3)
        #expect(service.displayPrices[.yearly] == "$29.99")
        #expect(service.displayPrices[.monthly] == "$4.99")
        #expect(service.displayPrices[.lifetime] == "$49.99")
    }

    @Test("本地沙盒：买年订生效、退款回落免费")
    func purchaseThenRefund() async throws {
        let session = try makeSession()
        let service = StoreKitService()
        service.activate()

        let transaction = try await session.buyProduct(identifier: ProProductID.Plan.yearly.productID)
        try await waitFor { service.tier == .pro(source: .subscription) }
        #expect(service.tier == .pro(source: .subscription))

        try await session.refundTransaction(identifier: UInt(transaction.id))
        try await waitFor { service.tier == .free }
        #expect(service.tier == .free)
    }

    @Test("本地沙盒：走 App 自己的购买入口也能当场解锁")
    func purchaseThroughService() async throws {
        let session = try makeSession()
        let service = StoreKitService()
        service.activate()
        await service.loadProducts()

        try await service.purchase(.yearly)
        #expect(service.tier == .pro(source: .subscription))

        try await waitFor {
            await service.refreshEntitlements()
            return service.tier == .pro(source: .subscription)
        }
    }

    @Test("本地沙盒：终身买断优先于订阅，恢复购买仍保持 Pro")
    func lifetimeWinsAndRestores() async throws {
        let session = try makeSession()
        let service = StoreKitService()
        service.activate()

        _ = try await session.buyProduct(identifier: ProProductID.Plan.monthly.productID)
        _ = try await session.buyProduct(identifier: ProProductID.Plan.lifetime.productID)
        // 同一进程内连续买两笔时，第二笔进 `currentEntitlements` 有一小段传播延迟，
        // 这里按「现货账」重算并轮询——App 回前台走的也是这条路。
        try await waitFor {
            await service.refreshEntitlements()
            return service.tier == .pro(source: .lifetime)
        }
        #expect(service.tier == .pro(source: .lifetime))

        try await service.restore()
        #expect(service.tier == .pro(source: .lifetime))
    }
}
