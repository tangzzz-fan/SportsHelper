import Foundation

public protocol EntitlementProviding: Sendable {
    var tier: ProTier { get }
    var availablePlans: [ProProductID.Plan] { get }
    func purchase(_ plan: ProProductID.Plan) async throws
    func restore() async throws
}
