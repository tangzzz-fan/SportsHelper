import SwiftUI
import DongKeCore

extension PaywallSheet {
    var footer: some View {
        footerBody
            .padding(.horizontal, 16)
    }

    /// 大字号时这段直接跟在内容后面，外层已经有 16 的边距，不能再加。
    var footerBody: some View {
        VStack(spacing: 8) {
            if let notice {
                Text(notice)
                    .font(Typography.meta)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
            }

            ctaButton

            Text(finePrint)
                .font(Typography.micro)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier(A11y.Paywall.finePrint)

            linkRows
        }
        .padding(.top, 12)
        .padding(.bottom, 8)
        .background(.bar)
    }

    private var ctaButton: some View {
        Button(action: buy) {
            Group {
                if isBusy {
                    ProgressView()
                        .tint(Theme.callToActionInk(for: colorScheme))
                } else {
                    Text(ctaTitle)
                }
            }
            .font(Typography.buttonLabel)
            .foregroundStyle(Theme.callToActionInk(for: colorScheme))
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(hasPrices ? Theme.accent(for: colorScheme) : Color.secondary.opacity(0.3))
            .clipShape(RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous))
        }
        .buttonStyle(PressableGlassStyle())
        .disabled(isBusy || !hasPrices)
        .accessibilityIdentifier(A11y.Paywall.purchase)
    }

    private var ctaTitle: String {
        guard hasPrices else { return String(localized: "请先加载价格") }
        if store.trialDays[selected] != nil {
            return String(localized: "开始 \(store.trialDays[selected] ?? 0) 天免费试用")
        }
        switch selected {
        case .yearly, .monthly: return String(localized: "订阅 Pro")
        case .lifetime: return String(localized: "一次买断")
        }
    }

    private var finePrint: String {
        guard hasPrices else {
            return String(localized: "价格取不到时不会发起任何购买。")
        }
        let price = priceText(selected)
        switch selected {
        case .yearly, .monthly:
            let period = selected == .yearly ? String(localized: "年") : String(localized: "月")
            if let days = store.trialDays[selected] {
                return String(localized: "\(days) 天试用后按 \(price)/\(period) 自动续费，可在系统设置中随时取消。")
            }
            return String(localized: "按 \(price)/\(period) 自动续费，可在系统设置中随时取消。")
        case .lifetime:
            return String(localized: "一次付清 \(price)，不再续费。")
        }
    }

    /// 3.1.2：恢复购买必须一眼看得见，所以给强调色并单独一行，不混进法务小字。
    private var linkRows: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(spacing: 8) {
                    actionLinks
                    legalLinks
                }
            } else {
                // 英文四个链接一行放不下，`ViewThatFits` 自动退回两行；
                // 3.1.2 只要求它们可见，不强求一行。
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 12) {
                        actionLinks
                        dot
                        legalLinks
                    }
                    VStack(spacing: 8) {
                        actionLinks
                        legalLinks
                    }
                }
            }
        }
        .font(Typography.micro)
        .frame(maxWidth: .infinity)
    }

    private var actionLinks: some View {
        HStack(spacing: 12) {
            Button("恢复购买", action: restore)
                .foregroundStyle(Theme.accent(for: colorScheme))
                .accessibilityIdentifier(A11y.Paywall.restore)
            dot
            Button("兑换码") { showOfferCode = true }
                .foregroundStyle(.secondary)
                .accessibilityIdentifier(A11y.Paywall.offerCode)
        }
    }

    private var legalLinks: some View {
        HStack(spacing: 12) {
            Link("隐私政策", destination: PaywallLinks.privacy)
            dot
            Link("使用条款", destination: PaywallLinks.terms)
        }
        .foregroundStyle(.secondary)
    }

    private var dot: some View {
        Text("·").foregroundStyle(.tertiary)
    }

    private func buy() {
        guard isBusy == false, hasPrices else { return }
        isBusy = true
        notice = nil
        Task {
            do {
                try await store.purchase(selected)
                isBusy = false
                if case .pro = store.tier {
                    LocalCounters.shared.increment(.purchaseSucceeded)
                    onResult(.purchased)
                    dismiss()
                }
            } catch {
                isBusy = false
                notice = message(for: error)
            }
        }
    }

    private func restore() {
        guard isBusy == false else { return }
        LocalCounters.shared.increment(.restoreTapped)
        isBusy = true
        notice = nil
        Task {
            do {
                try await store.restore()
                isBusy = false
                if case .pro = store.tier {
                    notice = String(localized: "已恢复购买。")
                    onResult(.restored)
                } else {
                    notice = String(localized: "这个 Apple ID 下没有可恢复的动刻 Pro。")
                }
            } catch {
                isBusy = false
                let reason = (error as? LocalizedError)?.errorDescription ?? String(localized: "请稍后再试")
                notice = String(localized: "恢复失败：\(reason)")
            }
        }
    }

    private func message(for error: Error) -> String {
        (error as? LocalizedError)?.errorDescription ?? String(localized: "购买没完成，请稍后再试。")
    }
}

enum PaywallLinks {
    static let privacy = URL(string: "https://dongke.app/privacy")!
    static let terms = URL(string: "https://dongke.app/terms")!
}
