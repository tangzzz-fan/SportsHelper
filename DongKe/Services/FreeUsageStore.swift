import Foundation
import DongKeCore
import os

private let quotaLog = Logger(subsystem: "app.dongke.ios", category: "monetization")

/// 免费体验次数账本。
///
/// 存 Keychain 而不是 UserDefaults：`DataResetService.clearAll` 只清 `dk.` 前缀与
/// AI Key，这份账本必须活过「清空全部数据」，否则点一下就白嫖一次额度。
@MainActor
@Observable
final class FreeUsageStore {
    static let shared = FreeUsageStore()
    private static let account = "dongke.quota.ledger"

    private let secrets: SecretStoring
    private(set) var ledger: FreeQuotaLedger

    init(secrets: SecretStoring = KeychainService()) {
        self.secrets = secrets
        var ledger = Self.readLedger(from: secrets)
        #if DEBUG
        if ProcessInfo.processInfo.environment["DK_RESET_QUOTA"] == "1" {
            ledger = FreeQuotaLedger()
            quotaLog.notice("quota reset by env")
        }
        #endif
        self.ledger = ledger
        persist()
    }

    var snapshot: FreeUsageSnapshot { ledger.snapshot }

    func decision(for feature: ProFeature, tier: ProTier) -> GateDecision {
        FreeQuotaPolicy.evaluate(feature: feature, tier: tier, usage: ledger.snapshot)
    }

    @discardableResult
    func recordImport(source: PlanSource) -> Bool {
        guard FreeQuotaPolicy.shouldConsumeImport(source: source) else { return false }
        ledger.recordImport()
        persist()
        return true
    }

    @discardableResult
    func recordWatchSync(sessionID: String) -> Bool {
        let counted = ledger.recordWatchSync(sessionID: sessionID)
        if counted {
            persist()
        }
        return counted
    }

    func recordReceiptCopy() {
        ledger.recordReceiptCopy()
        persist()
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(ledger),
              let text = String(data: data, encoding: .utf8) else {
            quotaLog.error("quota ledger encode failed")
            return
        }
        do {
            try secrets.store(text, for: Self.account)
        } catch {
            quotaLog.error("quota ledger persist failed: \(String(describing: error), privacy: .public)")
        }
    }

    private static func readLedger(from secrets: SecretStoring) -> FreeQuotaLedger {
        guard let text = secrets.secret(for: account),
              let data = text.data(using: .utf8),
              let ledger = try? JSONDecoder().decode(FreeQuotaLedger.self, from: data)
        else { return FreeQuotaLedger() }
        return ledger
    }
}
