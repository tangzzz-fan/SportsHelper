import Foundation
import Testing

@testable import DongKeCore

struct FreeQuotaLedgerTests {
    @Test("新账本的计数全为零，快照也是零")
    func freshLedgerIsEmpty() {
        let ledger = FreeQuotaLedger()
        #expect(ledger.snapshot == FreeUsageSnapshot())
        #expect(ledger.countedWatchSessionIDs.isEmpty)
    }

    @Test("同一节训练重复上报只计一次")
    func sameSessionCountsOnce() {
        var ledger = FreeQuotaLedger()
        let first = ledger.recordWatchSync(sessionID: "session-a")
        let second = ledger.recordWatchSync(sessionID: "session-a")
        #expect(first)
        #expect(!second)
        #expect(ledger.watchSyncCount == 1)
    }

    @Test("不同训练各自计一次")
    func differentSessionsCountSeparately() {
        var ledger = FreeQuotaLedger()
        let a = ledger.recordWatchSync(sessionID: "session-a")
        let b = ledger.recordWatchSync(sessionID: "session-b")
        #expect(a)
        #expect(b)
        #expect(ledger.watchSyncCount == 2)
    }

    @Test("只记得最近十节训练，更早的会话重连会再计一次")
    func remembersOnlyRecentSessions() {
        var ledger = FreeQuotaLedger()
        for index in 1...10 {
            let counted = ledger.recordWatchSync(sessionID: "session-\(index)")
            #expect(counted)
        }
        #expect(ledger.watchSyncCount == 10)
        #expect(ledger.countedWatchSessionIDs == (1...10).map { "session-\($0)" })

        let eleventh = ledger.recordWatchSync(sessionID: "session-11")
        #expect(eleventh)
        #expect(ledger.countedWatchSessionIDs.first == "session-2")
        #expect(ledger.countedWatchSessionIDs.count == 10)

        let revisited = ledger.recordWatchSync(sessionID: "session-1")
        #expect(revisited)
        #expect(ledger.watchSyncCount == 12)
    }

    @Test("导入与回执计数各自独立累加")
    func importAndReceiptCounts() {
        var ledger = FreeQuotaLedger()
        ledger.recordImport()
        ledger.recordImport()
        ledger.recordReceiptCopy()
        #expect(
            ledger.snapshot == FreeUsageSnapshot(importCount: 2, watchSyncCount: 0, receiptCopyCount: 1)
        )
    }

    @Test("账本能原样存取，Keychain 往返不丢计数")
    func codableRoundTrip() throws {
        var ledger = FreeQuotaLedger()
        ledger.recordImport()
        ledger.recordWatchSync(sessionID: "session-a")
        ledger.recordReceiptCopy()

        let data = try JSONEncoder().encode(ledger)
        let restored = try JSONDecoder().decode(FreeQuotaLedger.self, from: data)
        #expect(restored == ledger)
        #expect(restored.snapshot == FreeUsageSnapshot(importCount: 1, watchSyncCount: 1, receiptCopyCount: 1))
    }
}
