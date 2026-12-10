import Foundation
import StoreKit
import DongKeCore
import os

private let moneyLog = Logger(subsystem: "app.dongke.ios", category: "monetization")

enum StoreKitServiceError: LocalizedError {
    case productUnavailable
    case verificationFailed
    case pending
    case userCancelled

    var errorDescription: String? {
        switch self {
        case .productUnavailable: String(localized: "商品信息暂时拿不到，请检查网络后重试。")
        case .verificationFailed: String(localized: "这笔交易没能通过系统校验，请稍后再试。")
        case .pending: String(localized: "购买正在等待批准，通过后会自动生效。")
        case .userCancelled: String(localized: "购买已取消。")
        }
    }
}

@MainActor
@Observable
final class StoreKitService: EntitlementProviding {
    static let shared = StoreKitService()

    private(set) var tier: ProTier = .free
    private(set) var displayPrices: [ProProductID.Plan: String] = [:]
    private(set) var numericPrices: [ProProductID.Plan: Double] = [:]
    private(set) var trialDays: [ProProductID.Plan: Int] = [:]
    private(set) var isLoadingProducts = false

    private var products: [String: Product] = [:]
    private var updatesTask: Task<Void, Never>?
    private var forcedTier: ProTier?

    var availablePlans: [ProProductID.Plan] { ProProductID.displayOrder }

    init() {
        #if DEBUG
        let environment = ProcessInfo.processInfo.environment
        if environment["DK_FORCE_PRO"] == "1" {
            forcedTier = .pro(source: .lifetime)
        }
        if environment["DK_FORCE_FREE"] == "1" {
            forcedTier = .free
        }
        if let forcedTier {
            tier = forcedTier
        }
        #endif
    }

    func activate() {
        guard updatesTask == nil else { return }
        #if DEBUG
        // 截图模式：不碰 StoreKit 的真实查询。模拟器上没有沙盒配置时，
        // `currentEntitlements` 会拉出系统 Apple 账户登录框，挡住整屏。
        if ProcessInfo.processInfo.environment["DK_FAKE_PRODUCTS"] == "1" {
            Task { await loadProducts() }
            return
        }
        #endif
        guard forcedTier == nil else {
            // 截图/调试时权益被强制，但付费墙仍要有真实价格，否则商品卡片是空的。
            moneyLog.notice("tier forced by env, transaction listener skipped")
            Task { await loadProducts() }
            return
        }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                await self?.apply(update)
            }
        }
        Task { await refreshEntitlements() }
        Task { await loadProducts() }
    }

    func loadProducts() async {
        isLoadingProducts = true
        defer { isLoadingProducts = false }
        #if DEBUG
        if ProcessInfo.processInfo.environment["DK_PRODUCTS_FAIL"] == "1" {
            displayPrices = [:]
            trialDays = [:]
            moneyLog.notice("products forced empty by env")
            return
        }
        // 截图专用：`simctl launch` 不带 scheme 的 StoreKit 配置，商品恒为空，
        // 付费墙永远停在失败态。给一组固定价目只为校对排版，不参与任何判断。
        if ProcessInfo.processInfo.environment["DK_FAKE_PRODUCTS"] == "1" {
            displayPrices = [.yearly: "$29.99", .monthly: "$4.99", .lifetime: "$49.99"]
            numericPrices = [.yearly: 29.99, .monthly: 4.99, .lifetime: 49.99]
            trialDays = [.yearly: 14]
            moneyLog.notice("products faked by env")
            return
        }
        #endif
        do {
            let loaded = try await Product.products(for: availablePlans.map(\.productID))
            products = Dictionary(uniqueKeysWithValues: loaded.map { ($0.id, $0) })
            displayPrices = Dictionary(
                uniqueKeysWithValues: loaded.compactMap { product in
                    guard let plan = availablePlans.first(where: { $0.productID == product.id }) else {
                        return nil
                    }
                    return (plan, product.displayPrice)
                }
            )
            trialDays = Dictionary(
                uniqueKeysWithValues: loaded.compactMap { product in
                    guard let plan = availablePlans.first(where: { $0.productID == product.id }),
                          let offer = product.subscription?.introductoryOffer,
                          offer.paymentMode == .freeTrial
                    else { return nil }
                    return (plan, Self.days(in: offer.period))
                }
            )
            numericPrices = Dictionary(
                uniqueKeysWithValues: loaded.compactMap { product in
                    guard let plan = availablePlans.first(where: { $0.productID == product.id }) else {
                        return nil
                    }
                    return (plan, NSDecimalNumber(decimal: product.price).doubleValue)
                }
            )
            moneyLog.notice("products=\(loaded.count, privacy: .public)")
        } catch {
            moneyLog.error("loadProducts failed: \(String(describing: error), privacy: .public)")
        }
    }

    private static func days(in period: Product.SubscriptionPeriod) -> Int {
        switch period.unit {
        case .day: period.value
        case .week: period.value * 7
        case .month: period.value * 30
        case .year: period.value * 365
        @unknown default: period.value
        }
    }

    func refreshEntitlements() async {
        if let forcedTier {
            tier = forcedTier
            return
        }
        var snapshots: [EntitlementSnapshot] = []
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let transaction):
                snapshots.append(
                    EntitlementSnapshot(
                        productID: transaction.productID,
                        expirationDate: transaction.expirationDate,
                        revocationDate: transaction.revocationDate
                    )
                )
            case .unverified(let transaction, let error):
                moneyLog.error(
                    "unverified entitlement \(transaction.productID, privacy: .public): \(String(describing: error), privacy: .public)"
                )
            }
        }
        tier = EntitlementEvaluator.tier(from: snapshots)
        moneyLog.notice("entitlements=\(snapshots.count, privacy: .public)")
    }

    func purchase(_ plan: ProProductID.Plan) async throws {
        guard forcedTier == nil else { return }
        let product: Product
        if let cached = products[plan.productID] {
            product = cached
        } else {
            await loadProducts()
            guard let loaded = products[plan.productID] else {
                throw StoreKitServiceError.productUnavailable
            }
            product = loaded
        }

        switch try await product.purchase() {
        case .success(let verification):
            guard case .verified(let transaction) = verification else {
                throw StoreKitServiceError.verificationFailed
            }
            await transaction.finish()
            // 刚付完款，`currentEntitlements` 有几秒传播延迟；先按已购档位抬上去，
            // 一秒后再按现货账纠正（例如刚买就被撤销）。
            tier = plan == .lifetime ? .pro(source: .lifetime) : .pro(source: .subscription)
            Task { [weak self] in
                try? await Task.sleep(for: .seconds(1))
                await self?.refreshEntitlements()
            }
        case .pending:
            throw StoreKitServiceError.pending
        case .userCancelled:
            throw StoreKitServiceError.userCancelled
        @unknown default:
            throw StoreKitServiceError.productUnavailable
        }
    }

    func restore() async throws {
        guard forcedTier == nil else { return }
        try await AppStore.sync()
        await refreshEntitlements()
    }

    private func apply(_ result: VerificationResult<Transaction>) async {
        guard case .verified(let transaction) = result else {
            moneyLog.error("unverified transaction ignored")
            return
        }
        await transaction.finish()
        await refreshEntitlements()
    }
}
