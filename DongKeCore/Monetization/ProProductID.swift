import Foundation

public enum ProProductID {
    public enum Plan: String, CaseIterable, Sendable {
        case yearly
        case monthly
        case lifetime

        public var productID: String {
            switch self {
            case .yearly: "app.dongke.pro.yearly"
            case .monthly: "app.dongke.pro.monthly"
            case .lifetime: "app.dongke.pro.lifetime"
            }
        }
    }

    public static let displayOrder: [Plan] = [.yearly, .monthly, .lifetime]

    public static func yearlySavingPercent(yearlyPrice: Double, monthlyPrice: Double) -> Int? {
        guard yearlyPrice.isFinite, monthlyPrice.isFinite,
              yearlyPrice > 0, monthlyPrice > 0 else { return nil }
        let saving = 1 - yearlyPrice / (monthlyPrice * 12)
        guard saving > 0 else { return nil }
        return Int((saving * 100).rounded())
    }
}
