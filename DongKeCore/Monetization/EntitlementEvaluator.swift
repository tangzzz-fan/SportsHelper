import Foundation

public struct EntitlementSnapshot: Equatable, Sendable {
    public var productID: String
    public var expirationDate: Date?
    public var revocationDate: Date?

    public init(productID: String, expirationDate: Date?, revocationDate: Date?) {
        self.productID = productID
        self.expirationDate = expirationDate
        self.revocationDate = revocationDate
    }
}

public enum EntitlementEvaluator {
    public static func tier(from snapshots: [EntitlementSnapshot], now: Date = Date()) -> ProTier {
        let valid = snapshots.filter { $0.revocationDate == nil }

        if valid.contains(where: { ProProductID.plan(for: $0.productID) == .lifetime }) {
            return .pro(source: .lifetime)
        }

        let hasActiveSubscription = valid.contains { snapshot in
            let plan = ProProductID.plan(for: snapshot.productID)
            let isSubscription = plan == .yearly || plan == .monthly
            guard isSubscription, let expiration = snapshot.expirationDate else { return false }
            return expiration > now
        }
        return hasActiveSubscription ? .pro(source: .subscription) : .free
    }
}
