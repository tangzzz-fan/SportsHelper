import Foundation

/// 一次入口判定的状态：要不要弹付费墙，以及「买了之后该怎么接着做」。
///
/// 四个入口（导入、腕上跟练、回执、减载）都用它，不是为了省几行代码，而是因为
/// 「拦下 → 买 → 续接」这条路上有三种收场方式（买成、关掉、还是免费），
/// 各写一遍必然走岔：有的买完要用户再点一次，有的把上次的操作弄丢。
public struct PaywallGate: Equatable, Sendable {
    /// 当前正在展示的付费墙语境。`nil` 表示没在展示。
    public private(set) var presentedFeature: ProFeature?
    /// 被拦下来的那次操作，买成后要替用户接着做完。
    public private(set) var blockedFeature: ProFeature?

    public init() {}

    /// 返回 true 表示放行，调用方直接继续；false 表示已拦下，应展示付费墙。
    public mutating func admit(
        _ feature: ProFeature,
        tier: ProTier,
        usage: FreeUsageSnapshot
    ) -> Bool {
        switch FreeQuotaPolicy.evaluate(feature: feature, tier: tier, usage: usage) {
        case .allowed:
            // 已经放行了，就没有「买完接着做」这回事；留着旧账会让下一次续接跑错操作
            // （典型场景：拦住 → 买成 → 又点一次同一个入口）。
            presentedFeature = nil
            blockedFeature = nil
            return true
        case .requiresPro:
            presentedFeature = feature
            blockedFeature = feature
            return false
        }
    }

    /// 用户关掉了付费墙：这次操作作废，下次再点时重新判定。
    public mutating func cancel() {
        presentedFeature = nil
        blockedFeature = nil
    }

    /// 权益有变。买成了就返回该续接的操作，并且只返回一次。
    ///
    /// `presentedFeature` 无论买没买成都要清掉：它是「正在展示」的标记，弹层既然收了
    /// 就得复位。留着它会让下一次同一个入口被拦时值没变化，观察者收不到通知，付费墙再也弹不出来。
    public mutating func settle(tier: ProTier) -> ProFeature? {
        presentedFeature = nil
        guard case .pro = tier else { return nil }
        let pending = blockedFeature
        blockedFeature = nil
        return pending
    }
}
