import Foundation
import Testing

@testable import DongKeCore

struct ProProductIDTests {
    @Test("商品 ID 与方案展示顺序：年订主推排第一")
    func productIdentifiersAndOrder() {
        #expect(ProProductID.Plan.yearly.productID == "app.dongke.pro.yearly")
        #expect(ProProductID.Plan.monthly.productID == "app.dongke.pro.monthly")
        #expect(ProProductID.Plan.lifetime.productID == "app.dongke.pro.lifetime")
        #expect(ProProductID.displayOrder == [.yearly, .monthly, .lifetime])
        #expect(ProProductID.plan(for: "app.dongke.pro.yearly") == .yearly)
        #expect(ProProductID.plan(for: "app.dongke.pro.lifetime") == .lifetime)
        #expect(ProProductID.plan(for: "com.other.pro") == nil)
    }

    @Test("年订相对按月付费的折扣率取整，异常价格与不划算时不输出数字")
    func yearlySavingPercent() {
        // 美区 29.99/年 vs 4.99/月：按月付满一年 59.88，省 49.9% → 50
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 29.99, monthlyPrice: 4.99) == 50)
        // 国区 68/年 vs 12/月：按月付满一年 144，省 52.8% → 53
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 68, monthlyPrice: 12) == 53)
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 0, monthlyPrice: 12) == nil)
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 68, monthlyPrice: 0) == nil)
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: -1, monthlyPrice: 12) == nil)
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 68, monthlyPrice: -12) == nil)
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 68, monthlyPrice: .infinity) == nil)
        // 年订比按月还贵、或与按月付满一年同价时不给「负折扣 / 0 折扣」
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 200, monthlyPrice: 10) == nil)
        #expect(ProProductID.yearlySavingPercent(yearlyPrice: 120, monthlyPrice: 10) == nil)
    }
}
