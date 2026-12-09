import Foundation

public enum WatchSyncAdmission: Equatable, Sendable {
    /// 放行。`consumesQuota` 为真才需要在账本上记一节——同一节的后续推送不再扣。
    case admitted(consumesQuota: Bool)
    case requiresPro
}

/// 腕上跟练的门禁。
///
/// 手机每推进一组就重发一帧上下文，所以判定不能只看用量：必须先按 `sessionId`
/// 认出「这一节已经算过了」。否则练一节四组的课，免费额度会在第二组就用光。
public enum WatchSyncGate {
    public static func evaluate(
        sessionID: String,
        tier: ProTier,
        ledger: FreeQuotaLedger
    ) -> WatchSyncAdmission {
        if case .pro = tier {
            return .admitted(consumesQuota: false)
        }
        guard ledger.countedWatchSessionIDs.contains(sessionID) == false else {
            return .admitted(consumesQuota: false)
        }
        switch FreeQuotaPolicy.evaluate(feature: .watchSync, tier: .free, usage: ledger.snapshot) {
        case .allowed:
            return .admitted(consumesQuota: true)
        case .requiresPro:
            return .requiresPro
        }
    }
}
