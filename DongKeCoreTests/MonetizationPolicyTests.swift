import Foundation
import Testing

@testable import DongKeCore

struct MonetizationPolicyTests {
    private let exhausted = FreeUsageSnapshot(
        importCount: 99,
        watchSyncCount: 99,
        receiptCopyCount: 99
    )

    @Test("Pro 用户对四项权益一律放行，且不计免费剩余次数")
    func proTierAlwaysAllowed() {
        for source in [ProSource.subscription, .lifetime] {
            for feature in ProFeature.allCases {
                #expect(
                    FreeQuotaPolicy.evaluate(feature: feature, tier: .pro(source: source), usage: exhausted)
                        == .allowed(remainingFree: nil)
                )
            }
        }
    }

    @Test("免费用户导入前两次放行并给出剩余次数，之后要求 Pro")
    func freeImportQuota() {
        #expect(
            FreeQuotaPolicy.evaluate(feature: .unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 0))
                == .allowed(remainingFree: 2)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 1))
                == .allowed(remainingFree: 1)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 2))
                == .requiresPro(.unlimitedImport)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 5))
                == .requiresPro(.unlimitedImport)
        )
    }

    @Test("免费用户 Watch 同步前三次放行，第四次要求 Pro")
    func freeWatchSyncQuota() {
        #expect(
            FreeQuotaPolicy.evaluate(feature: .watchSync, tier: .free, usage: FreeUsageSnapshot(watchSyncCount: 0))
                == .allowed(remainingFree: 3)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .watchSync, tier: .free, usage: FreeUsageSnapshot(watchSyncCount: 2))
                == .allowed(remainingFree: 1)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .watchSync, tier: .free, usage: FreeUsageSnapshot(watchSyncCount: 3))
                == .requiresPro(.watchSync)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .watchSync, tier: .free, usage: FreeUsageSnapshot(watchSyncCount: 9))
                == .requiresPro(.watchSync)
        )
    }

    @Test("免费用户回执只免费复制一次，减载周开关一律要求 Pro")
    func freeReceiptAndDeload() {
        #expect(
            FreeQuotaPolicy.evaluate(feature: .trainingReceipt, tier: .free, usage: FreeUsageSnapshot(receiptCopyCount: 0))
                == .allowed(remainingFree: 1)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .trainingReceipt, tier: .free, usage: FreeUsageSnapshot(receiptCopyCount: 1))
                == .requiresPro(.trainingReceipt)
        )
        for usage in [FreeUsageSnapshot(), exhausted] {
            #expect(
                FreeQuotaPolicy.evaluate(feature: .autoDeload, tier: .free, usage: usage)
                    == .requiresPro(.autoDeload)
            )
        }
    }

    @Test("计数器被写坏成负数时按零算，不会把额度放大")
    func freeQuotaClampsCorruptUsage() {
        #expect(
            FreeQuotaPolicy.evaluate(feature: .unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: -1))
                == .allowed(remainingFree: 2)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .watchSync, tier: .free, usage: FreeUsageSnapshot(watchSyncCount: -50))
                == .allowed(remainingFree: 3)
        )
    }

    @Test("只有 AI 与粘贴来源消耗免费导入额度，本地生成与手动创建永不消耗")
    func importConsumptionOnlyForMachineSources() {
        #expect(FreeQuotaPolicy.shouldConsumeImport(source: .ai))
        #expect(FreeQuotaPolicy.shouldConsumeImport(source: .pasteJSON))
        #expect(FreeQuotaPolicy.shouldConsumeImport(source: .pasteText))
        #expect(!FreeQuotaPolicy.shouldConsumeImport(source: .generated))
        #expect(!FreeQuotaPolicy.shouldConsumeImport(source: .manual))
    }

    @Test("付费漏斗计数器落在本机计数器的命名空间里")
    func monetizationCounters() {
        #expect(LocalCounter(rawValue: "paywallShown")?.key == "dk.counter.paywallShown")
        #expect(LocalCounter(rawValue: "paywallDismissed")?.key == "dk.counter.paywallDismissed")
        #expect(LocalCounter(rawValue: "purchaseSucceeded")?.key == "dk.counter.purchaseSucceeded")
        #expect(LocalCounter(rawValue: "restoreTapped")?.key == "dk.counter.restoreTapped")
        #expect(LocalCounter(rawValue: "paywallShown")?.title.isEmpty == false)
    }

    @MainActor
    @Test("业务层只靠权益端口就能判定门禁，不需要 StoreKit")
    func gateFromEntitlementPort() async throws {
        let freeStore = StubEntitlement(tier: .free)
        let proStore = StubEntitlement(tier: .pro(source: .lifetime))
        #expect(
            FreeQuotaPolicy.evaluate(feature: .autoDeload, tier: freeStore.tier, usage: FreeUsageSnapshot())
                == .requiresPro(.autoDeload)
        )
        #expect(
            FreeQuotaPolicy.evaluate(feature: .autoDeload, tier: proStore.tier, usage: FreeUsageSnapshot())
                == .allowed(remainingFree: nil)
        )
        #expect(freeStore.availablePlans == ProProductID.displayOrder)
    }
}

@MainActor
private final class StubEntitlement: EntitlementProviding {
    let tier: ProTier

    init(tier: ProTier) {
        self.tier = tier
    }

    var availablePlans: [ProProductID.Plan] { ProProductID.displayOrder }

    func purchase(_ plan: ProProductID.Plan) async throws {}

    func restore() async throws {}
}
