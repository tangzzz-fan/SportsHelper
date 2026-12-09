import Foundation
import Testing
@testable import DongKeCore

/// 「拦一下、买完接着做」这件事的状态必须只有一份，否则四个入口各写一遍终会走岔：
/// 有的买完要用户再点一次，有的买完把上次的操作丢了。
@Suite("付费墙拦截与续接")
struct PaywallGateTests {
    private let pro = ProTier.pro(source: .lifetime)

    @Test("额度够就直接放行，不弹层")
    func admitsUnderQuota() {
        var gate = PaywallGate()
        let admitted = gate.admit(.unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 1))
        #expect(admitted)
        #expect(gate.presentedFeature == nil)
        #expect(gate.blockedFeature == nil)
    }

    @Test("额度用完就拦下，并记住这次想做什么")
    func blocksAndRemembers() {
        var gate = PaywallGate()
        let admitted = gate.admit(.unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 2))
        #expect(admitted == false)
        #expect(gate.presentedFeature == .unlimitedImport)
        #expect(gate.blockedFeature == .unlimitedImport)
    }

    @Test("减载对免费用户恒拦，与用量无关")
    func deloadBlocksWithoutUsage() {
        var gate = PaywallGate()
        let blocked = gate.admit(.autoDeload, tier: .free, usage: FreeUsageSnapshot())
        #expect(blocked == false)
        #expect(gate.presentedFeature == .autoDeload)
        let admittedForPro = gate.admit(.autoDeload, tier: pro, usage: FreeUsageSnapshot())
        #expect(admittedForPro)
        #expect(gate.blockedFeature == nil)
    }

    @Test("买成之后只续接一次，第二次问就没了")
    func settlesExactlyOnce() {
        var gate = PaywallGate()
        _ = gate.admit(.trainingReceipt, tier: .free, usage: FreeUsageSnapshot(receiptCopyCount: 1))
        let first = gate.settle(tier: pro)
        #expect(first == .trainingReceipt)
        #expect(gate.presentedFeature == nil)
        #expect(gate.blockedFeature == nil)
        let second = gate.settle(tier: pro)
        #expect(second == nil)
    }

    @Test("没买成不续接，待续接的操作留着")
    func keepsPendingWhileFree() {
        var gate = PaywallGate()
        _ = gate.admit(.watchSync, tier: .free, usage: FreeUsageSnapshot(watchSyncCount: 3))
        let whileFree = gate.settle(tier: .free)
        #expect(whileFree == nil)
        #expect(gate.blockedFeature == .watchSync)
        let afterPurchase = gate.settle(tier: pro)
        #expect(afterPurchase == .watchSync)
    }

    @Test("没买成也要复位「正在展示」，否则同一个入口再也弹不出来")
    func settleResetsPresentationEvenWhenFree() {
        var gate = PaywallGate()
        _ = gate.admit(.unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 2))
        #expect(gate.presentedFeature == .unlimitedImport)
        _ = gate.settle(tier: .free)
        #expect(gate.presentedFeature == nil)
        #expect(gate.blockedFeature == .unlimitedImport)
        // 再点一次同一个入口：值从 nil 变回来，观察者才会收到通知。
        _ = gate.admit(.unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 2))
        #expect(gate.presentedFeature == .unlimitedImport)
    }

    @Test("关掉付费墙等于放弃这次操作")
    func cancelDropsPending() {
        var gate = PaywallGate()
        _ = gate.admit(.unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 2))
        gate.cancel()
        #expect(gate.presentedFeature == nil)
        #expect(gate.blockedFeature == nil)
        let settled = gate.settle(tier: pro)
        #expect(settled == nil)
    }

    @Test("第二次拦截覆盖上一次，不会把旧操作一起续接")
    func laterBlockReplacesEarlier() {
        var gate = PaywallGate()
        _ = gate.admit(.unlimitedImport, tier: .free, usage: FreeUsageSnapshot(importCount: 2))
        _ = gate.admit(.trainingReceipt, tier: .free, usage: FreeUsageSnapshot(receiptCopyCount: 1))
        #expect(gate.blockedFeature == .trainingReceipt)
        let settled = gate.settle(tier: pro)
        #expect(settled == .trainingReceipt)
    }
}
