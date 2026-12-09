import Foundation
import Testing
@testable import DongKeCore

/// 手表同步是四个门禁里唯一「一次训练会调很多次」的：手机每推进一组就推一帧上下文。
/// 这些用例锁的是「一次会话只算一次」——否则练一节四组的课，体验额度在第二组就没了。
@Suite("手表同步门禁")
struct WatchSyncGateTests {
    private func ledger(syncs: Int, sessions: [String] = []) -> FreeQuotaLedger {
        FreeQuotaLedger(watchSyncCount: syncs, countedWatchSessionIDs: sessions)
    }

    @Test("Pro 恒放行，且不再扣免费额度")
    func proAlwaysAdmitted() {
        let used = ledger(syncs: 3, sessions: ["s1", "s2", "s3"])
        #expect(
            WatchSyncGate.evaluate(sessionID: "s4", tier: .pro(source: .subscription), ledger: used)
                == .admitted(consumesQuota: false)
        )
        #expect(
            WatchSyncGate.evaluate(sessionID: "s9", tier: .pro(source: .lifetime), ledger: used)
                == .admitted(consumesQuota: false)
        )
    }

    @Test("免费前三节新会话都放行，各自扣一次")
    func freeAdmitsUntilLimit() {
        #expect(
            WatchSyncGate.evaluate(sessionID: "s1", tier: .free, ledger: ledger(syncs: 0))
                == .admitted(consumesQuota: true)
        )
        #expect(
            WatchSyncGate.evaluate(sessionID: "s2", tier: .free, ledger: ledger(syncs: 1, sessions: ["s1"]))
                == .admitted(consumesQuota: true)
        )
        #expect(
            WatchSyncGate.evaluate(
                sessionID: "s3",
                tier: .free,
                ledger: ledger(syncs: 2, sessions: ["s1", "s2"])
            ) == .admitted(consumesQuota: true)
        )
    }

    @Test("同一节重复推送不扣次，也不因额度用完被拦")
    func repeatSessionStaysAdmitted() {
        let used = ledger(syncs: 3, sessions: ["s1", "s2", "s3"])
        #expect(
            WatchSyncGate.evaluate(sessionID: "s3", tier: .free, ledger: used)
                == .admitted(consumesQuota: false)
        )
        #expect(
            WatchSyncGate.evaluate(sessionID: "s1", tier: .free, ledger: used)
                == .admitted(consumesQuota: false)
        )
    }

    @Test("额度用完后的新会话被拦，且不记账")
    func newSessionBlockedAtLimit() {
        let used = ledger(syncs: 3, sessions: ["s1", "s2", "s3"])
        #expect(WatchSyncGate.evaluate(sessionID: "s4", tier: .free, ledger: used) == .requiresPro)
        #expect(used.watchSyncCount == 3)
    }

    @Test("练一节四组的课只扣一次：第 4 组仍在放行之列")
    func fourSetsOfOneSessionCostOne() {
        var counted = FreeQuotaLedger()
        for _ in 1...4 {
            let admission = WatchSyncGate.evaluate(sessionID: "s1", tier: .free, ledger: counted)
            guard case .admitted(let consumesQuota) = admission else {
                Issue.record("同一节第 4 组被拦了")
                return
            }
            if consumesQuota {
                counted.recordWatchSync(sessionID: "s1")
            }
        }
        #expect(counted.watchSyncCount == 1)
        #expect(counted.countedWatchSessionIDs == ["s1"])
    }
}
