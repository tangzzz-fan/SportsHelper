import Foundation

public struct FreeQuotaLedger: Equatable, Sendable, Codable {
    public static let maxRememberedWatchSessions = 10

    public private(set) var importCount: Int
    public private(set) var watchSyncCount: Int
    public private(set) var receiptCopyCount: Int
    public private(set) var countedWatchSessionIDs: [String]

    public init(
        importCount: Int = 0,
        watchSyncCount: Int = 0,
        receiptCopyCount: Int = 0,
        countedWatchSessionIDs: [String] = []
    ) {
        self.importCount = importCount
        self.watchSyncCount = watchSyncCount
        self.receiptCopyCount = receiptCopyCount
        self.countedWatchSessionIDs = countedWatchSessionIDs
    }

    public var snapshot: FreeUsageSnapshot {
        FreeUsageSnapshot(
            importCount: importCount,
            watchSyncCount: watchSyncCount,
            receiptCopyCount: receiptCopyCount
        )
    }

    public mutating func recordImport() {
        importCount += 1
    }

    public mutating func recordReceiptCopy() {
        receiptCopyCount += 1
    }

    @discardableResult
    public mutating func recordWatchSync(sessionID: String) -> Bool {
        guard countedWatchSessionIDs.contains(sessionID) == false else { return false }
        countedWatchSessionIDs.append(sessionID)
        if countedWatchSessionIDs.count > Self.maxRememberedWatchSessions {
            countedWatchSessionIDs.removeFirst(countedWatchSessionIDs.count - Self.maxRememberedWatchSessions)
        }
        watchSyncCount += 1
        return true
    }
}
