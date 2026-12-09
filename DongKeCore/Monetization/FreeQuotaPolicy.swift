import Foundation

public struct FreeUsageSnapshot: Equatable, Sendable {
    public var importCount: Int
    public var watchSyncCount: Int
    public var receiptCopyCount: Int

    public init(importCount: Int = 0, watchSyncCount: Int = 0, receiptCopyCount: Int = 0) {
        self.importCount = importCount
        self.watchSyncCount = watchSyncCount
        self.receiptCopyCount = receiptCopyCount
    }
}

public enum GateDecision: Equatable, Sendable {
    case allowed(remainingFree: Int?)
    case requiresPro(ProFeature)
}

public enum FreeQuotaPolicy {
    public static let maxFreeImports = 2
    public static let maxFreeWatchSyncs = 3
    public static let maxFreeReceiptCopies = 1

    public static func shouldConsumeImport(source: PlanSource) -> Bool {
        switch source {
        case .ai, .pasteJSON, .pasteText: true
        case .generated, .manual: false
        }
    }

    public static func evaluate(
        feature: ProFeature,
        tier: ProTier,
        usage: FreeUsageSnapshot
    ) -> GateDecision {
        switch tier {
        case .pro:
            return .allowed(remainingFree: nil)
        case .free:
            switch feature {
            case .unlimitedImport:
                return decision(limit: maxFreeImports, used: usage.importCount, feature: feature)
            case .watchSync:
                return decision(limit: maxFreeWatchSyncs, used: usage.watchSyncCount, feature: feature)
            case .trainingReceipt:
                return decision(limit: maxFreeReceiptCopies, used: usage.receiptCopyCount, feature: feature)
            case .autoDeload:
                return .requiresPro(feature)
            }
        }
    }

    private static func decision(limit: Int, used: Int, feature: ProFeature) -> GateDecision {
        let remaining = max(0, limit - max(0, used))
        return remaining > 0 ? .allowed(remainingFree: remaining) : .requiresPro(feature)
    }
}
