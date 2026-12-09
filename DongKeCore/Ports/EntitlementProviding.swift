import Foundation

/// UI 与业务门禁只依赖这个端口，`StoreKitService` 是它唯一的系统实现。
@MainActor
public protocol EntitlementProviding: AnyObject {
    var tier: ProTier { get }
    var availablePlans: [ProProductID.Plan] { get }
    func purchase(_ plan: ProProductID.Plan) async throws
    func restore() async throws
}
