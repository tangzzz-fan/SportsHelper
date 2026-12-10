import SwiftUI
import DongKeCore

struct PaywallSheet: View {
    let feature: ProFeature?
    /// 付费墙怎么收场由这里报出去：买成、恢复，还是关掉。
    var onResult: (PaywallOutcome) -> Void = { _ in }

    @Environment(StoreKitService.self) var store
    @Environment(\.dismiss) var dismiss
    @Environment(\.colorScheme) var colorScheme
    @Environment(\.dynamicTypeSize) var dynamicTypeSize

    @State var selected: ProProductID.Plan = .yearly
    @State var isBusy = false
    @State var notice: String?
    @State var showOfferCode = false

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    if hasPrices {
                        benefits
                        plans
                    } else if store.isLoadingProducts {
                        loadingCard
                    } else {
                        failureCard
                    }
                    // 大字号下把 CTA 留在文末：固定在底部会把价格挤出屏幕，
                    // 而 3.1.2 要求价格与购买按钮同屏看得到。
                    if dynamicTypeSize.isAccessibilitySize {
                        footerBody
                            .id("paywall.bottom")
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 12)
            }
            .onAppear {
                #if DEBUG
                // 大字模式下 CTA 在文末，截图需要先滚到底才看得到价格与按钮。
                // 首帧还没量完高度，滚了也会被后面的布局改回去，等一拍再滚。
                if ProcessInfo.processInfo.environment["DK_PAYWALL_BOTTOM"] == "1" {
                    Task {
                        try? await Task.sleep(for: .milliseconds(400))
                        proxy.scrollTo("paywall.bottom", anchor: .bottom)
                    }
                }
                #endif
            }
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom) {
            if dynamicTypeSize.isAccessibilitySize == false {
                footer
            }
        }
        // 付费墙不透明：玻璃材质会把身后今日页的绿色按钮糊成一块色斑，
        // 价格与条款的可读性优先于透光。
        .presentationBackground(Color(uiColor: .systemGroupedBackground))
        .presentationDetents([.fraction(0.88), .large])
        .presentationDragIndicator(.visible)
        .presentationCornerRadius(Theme.Radius.glassSheet)
        .dongKeOfferCodeRedemption(isPresented: $showOfferCode)
        .accessibilityIdentifier(A11y.Paywall.root)
        .onAppear {
            LocalCounters.shared.increment(.paywallShown)
        }
    }

    var hasPrices: Bool {
        ProProductID.displayOrder.allSatisfy { store.displayPrices[$0] != nil }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 7) {
                Text("解锁动刻 Pro")
                    .font(Typography.pageTitle)
                    .accessibilityIdentifier(A11y.Paywall.title)
                Text(headline)
                    .font(Typography.body)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier(A11y.Paywall.headline)
            }
            Spacer(minLength: 0)
            Button {
                LocalCounters.shared.increment(.paywallDismissed)
                onResult(.dismissed)
                dismiss()
            } label: {
                Image(systemName: Icons.close)
                    .font(.system(size: 13, weight: .semibold))
                    .frame(width: 32, height: 32)
                    .background(.quaternary, in: Circle())
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("关闭")
            .accessibilityIdentifier(A11y.Paywall.close)
        }
        .padding(.top, 16)
    }

    private var headline: String {
        switch feature {
        case .unlimitedImport: String(localized: "AI 导入体验已用完。升级后，粘贴任意计划都不再计数。")
        case .watchSync: String(localized: "Apple Watch 腕上跟练的体验次数用完了。升级后每一节都能同步。")
        case .trainingReceipt: String(localized: "回执复制体验已用完。升级后可以随时把最近四周交给 AI 修订。")
        case .autoDeload: String(localized: "自动减载是 Pro 能力。也可以继续手动在计划里调整。")
        case nil: String(localized: "免费版能练完每一节。Pro 把 AI 导入、腕上跟练和回执补齐。")
        }
    }

    private var benefits: some View {
        VStack(alignment: .leading, spacing: 12) {
            benefit(
                icon: Icons.pro,
                title: String(localized: "无限 AI 导入与粘贴"),
                note: String(localized: "免费版共 \(FreeQuotaPolicy.maxFreeImports) 次，Pro 不限次数")
            )
            benefit(
                icon: Icons.watch,
                title: String(localized: "Apple Watch 腕上跟练"),
                note: String(localized: "免费 \(FreeQuotaPolicy.maxFreeWatchSyncs) 节，Pro 无限节")
            )
            benefit(
                icon: Icons.receipt,
                title: String(localized: "训练回执，带 4 周记录回流 AI"),
                note: AppLanguage.text(
                    "免费可复制 \(FreeQuotaPolicy.maxFreeReceiptCopies) 次，Pro 不限",
                    FreeQuotaPolicy.maxFreeReceiptCopies == 1
                        ? "1 free copy, unlimited with Pro"
                        : "\(FreeQuotaPolicy.maxFreeReceiptCopies) free copies, unlimited with Pro"
                )
            )
            benefit(
                icon: Icons.deload,
                title: String(localized: "每 4 周自动减载"),
                note: String(localized: "按完成率降量，不靠自觉")
            )
        }
    }

    private func benefit(icon: String, title: String, note: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .regular))
                .foregroundStyle(Theme.accent(for: colorScheme))
                .frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Typography.rowTitle)
                Text(note)
                    .font(Typography.meta)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var loadingCard: some View {
        HStack(spacing: 12) {
            ProgressView()
            Text("正在取价格…")
                .font(Typography.secondary)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 72)
        .glassSurface(radius: Theme.Radius.card)
        .accessibilityIdentifier(A11y.Paywall.loading)
    }

    private var failureCard: some View {
        VStack(spacing: 14) {
            Image(systemName: Icons.retry)
                .font(.system(size: 22, weight: .regular))
                .foregroundStyle(.secondary)
            Text("商品信息暂时拿不到")
                .font(Typography.cardTitle)
            Text("可能是网络不稳或 App Store 正在维护。这里不会显示占位价格。")
                .font(Typography.meta)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
            Button("重试") {
                Task { await store.loadProducts() }
            }
            .font(Typography.buttonLabel)
            .buttonStyle(.bordered)
            .tint(Theme.accent(for: colorScheme))
            .accessibilityIdentifier(A11y.Paywall.retry)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .glassSurface(radius: Theme.Radius.card)
        .accessibilityIdentifier(A11y.Paywall.failure)
    }
}
