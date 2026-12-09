import Foundation
import Testing

@testable import DongKeCore

struct EntitlementEvaluatorTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    private func subscription(
        _ productID: String,
        expiresInDays days: Double?,
        revoked: Bool = false
    ) -> EntitlementSnapshot {
        EntitlementSnapshot(
            productID: productID,
            expirationDate: days.map { now.addingTimeInterval($0 * 86_400) },
            revocationDate: revoked ? now.addingTimeInterval(-86_400) : nil
        )
    }

    @Test("没有任何交易时是免费")
    func emptyIsFree() {
        #expect(EntitlementEvaluator.tier(from: [], now: now) == .free)
    }

    @Test("未过期的订阅识别为订阅 Pro")
    func activeSubscriptionIsPro() {
        #expect(
            EntitlementEvaluator.tier(from: [subscription("app.dongke.pro.yearly", expiresInDays: 30)], now: now)
                == .pro(source: .subscription)
        )
        #expect(
            EntitlementEvaluator.tier(from: [subscription("app.dongke.pro.monthly", expiresInDays: 10)], now: now)
                == .pro(source: .subscription)
        )
    }

    @Test("已过期的订阅回落免费")
    func expiredSubscriptionIsFree() {
        #expect(
            EntitlementEvaluator.tier(from: [subscription("app.dongke.pro.monthly", expiresInDays: -1)], now: now)
                == .free
        )
    }

    @Test("被撤销或退款的订阅即使未到期也回落免费")
    func revokedSubscriptionIsFree() {
        #expect(
            EntitlementEvaluator.tier(from: [subscription("app.dongke.pro.yearly", expiresInDays: 30, revoked: true)], now: now)
                == .free
        )
    }

    @Test("终身买断无到期日也算 Pro，且优先于订阅")
    func lifetimeWins() {
        let lifetime = EntitlementSnapshot(
            productID: "app.dongke.pro.lifetime",
            expirationDate: nil,
            revocationDate: nil
        )
        let active = subscription("app.dongke.pro.yearly", expiresInDays: 30)
        #expect(EntitlementEvaluator.tier(from: [lifetime], now: now) == .pro(source: .lifetime))
        #expect(EntitlementEvaluator.tier(from: [active, lifetime], now: now) == .pro(source: .lifetime))
    }

    @Test("被撤销的终身买断不生效")
    func revokedLifetimeIsFree() {
        let revoked = EntitlementSnapshot(
            productID: "app.dongke.pro.lifetime",
            expirationDate: nil,
            revocationDate: now.addingTimeInterval(-60)
        )
        #expect(EntitlementEvaluator.tier(from: [revoked], now: now) == .free)
    }

    @Test("不认识的商品、缺到期日的订阅都不放行")
    func unknownAndMissingExpiry() {
        let unknown = EntitlementSnapshot(productID: "com.other.pro", expirationDate: nil, revocationDate: nil)
        let missingExpiry = EntitlementSnapshot(
            productID: "app.dongke.pro.yearly",
            expirationDate: nil,
            revocationDate: nil
        )
        #expect(EntitlementEvaluator.tier(from: [unknown], now: now) == .free)
        #expect(EntitlementEvaluator.tier(from: [missingExpiry], now: now) == .free)
    }
}
