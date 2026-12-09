import Foundation
import Testing

@testable import DongKe
import DongKeCore

@MainActor
struct FreeUsageStoreTests {
    @Test("免费额度账本存在 dongke.quota.* 下，清空训练数据不会重置它")
    func quotaSurvivesDataReset() throws {
        let secrets = RecordingSecrets()
        let store = FreeUsageStore(secrets: secrets)
        store.recordImport(source: .pasteText)
        store.recordWatchSync(sessionID: "session-a")
        #expect(Set(secrets.writtenAccounts) == ["dongke.quota.ledger"])

        // DataResetService 清的是 ai.apiKey 与 dk. 前缀的 defaults，这里照做一遍。
        try secrets.store(nil, for: "ai.apiKey")

        let relaunched = FreeUsageStore(secrets: secrets)
        #expect(relaunched.snapshot.importCount == 1)
        #expect(relaunched.snapshot.watchSyncCount == 1)
    }

    @Test("本地规则与手动来源不扣免费导入额度")
    func localPlansDoNotConsumeQuota() {
        let secrets = RecordingSecrets()
        let store = FreeUsageStore(secrets: secrets)
        let generated = store.recordImport(source: .generated)
        let manual = store.recordImport(source: .manual)
        #expect(!generated)
        #expect(!manual)
        #expect(store.snapshot.importCount == 0)
    }

    @Test("同一节训练重复上报，额度只扣一次")
    func watchSyncCountsOncePerSession() {
        let secrets = RecordingSecrets()
        let store = FreeUsageStore(secrets: secrets)
        let first = store.recordWatchSync(sessionID: "session-a")
        let second = store.recordWatchSync(sessionID: "session-a")
        #expect(first)
        #expect(!second)
        #expect(store.snapshot.watchSyncCount == 1)
    }
}

private final class RecordingSecrets: SecretStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [String: String] = [:]
    private var writes: [String] = []

    var writtenAccounts: [String] {
        lock.withLock { writes }
    }

    func secret(for account: String) -> String? {
        lock.withLock { storage[account] }
    }

    func store(_ secret: String?, for account: String) throws {
        lock.withLock {
            storage[account] = secret
            writes.append(account)
        }
    }
}
