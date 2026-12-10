import SwiftUI
import DongKeCore

extension PaywallSheet {
    var plans: some View {
        VStack(spacing: 8) {
            ForEach(ProProductID.displayOrder, id: \.self) { plan in
                planCard(plan)
            }
        }
    }

    func planCard(_ plan: ProProductID.Plan) -> some View {
        let isSelected = plan == selected
        return Button {
            selected = plan
            notice = nil
        } label: {
            // 英文的「14-day free trial」比中文长一倍，横排一定挤爆：
            // 英文与无障碍字号一律走竖排（标题 / 徽章 / 说明 / 价格各占一行）。
            let stacked = dynamicTypeSize.isAccessibilitySize || AppLanguage.isEnglish
            HStack(alignment: stacked ? .top : .center, spacing: 12) {
                radio(isSelected ? Icons.paywallCheck : nil)
                if stacked {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(planTitle(plan))
                            .font(Typography.buttonLabel)
                            .foregroundStyle(.primary)
                        badgesRow(plan)
                        Text(planNote(plan))
                            .font(Typography.micro)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                        priceStack(plan, alignment: .leading)
                    }
                } else {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 8) {
                            Text(planTitle(plan))
                                .font(Typography.buttonLabel)
                                .foregroundStyle(.primary)
                            badgesRow(plan)
                        }
                        Text(planNote(plan))
                            .font(Typography.micro)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    priceStack(plan, alignment: .trailing)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background {
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .fill(isSelected ? Theme.accent(for: colorScheme).opacity(0.07) : Color.clear)
            }
            .overlay {
                RoundedRectangle(cornerRadius: Theme.Radius.card, style: .continuous)
                    .stroke(
                        isSelected ? Theme.accent(for: colorScheme) : Theme.Glass.stroke(colorScheme),
                        lineWidth: isSelected ? 1.5 : 0.5
                    )
            }
        }
        .buttonStyle(PressableGlassStyle())
        .accessibilityIdentifier(A11y.Paywall.plan(plan.rawValue))
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func radio(_ icon: String?) -> some View {
        ZStack {
            Circle()
                .strokeBorder(
                    icon == nil ? Color.secondary.opacity(0.4) : Theme.accent(for: colorScheme),
                    lineWidth: 1.5
                )
            if let icon {
                Circle()
                    .fill(Theme.accent(for: colorScheme))
                Image(systemName: icon)
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Theme.callToActionInk(for: colorScheme))
            }
        }
        .frame(width: 20, height: 20)
    }

    private func badgesRow(_ plan: ProProductID.Plan) -> some View {
        HStack(spacing: 8) {
            ForEach(badges(for: plan), id: \.self) { badge in
                Text(badge)
                    .font(Typography.capsLabel)
                    .foregroundStyle(Theme.accent(for: colorScheme))
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.accent(for: colorScheme).opacity(0.12), in: Capsule())
            }
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func priceStack(_ plan: ProProductID.Plan, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 4) {
            Text(priceText(plan))
                .font(Typography.buttonLabel)
                .foregroundStyle(.primary)
            Text(unitText(plan))
                .font(Typography.micro)
                .foregroundStyle(.secondary)
        }
    }

    private func planTitle(_ plan: ProProductID.Plan) -> String {
        switch plan {
        case .yearly: String(localized: "年订")
        case .monthly: String(localized: "月订")
        case .lifetime: String(localized: "终身买断")
        }
    }

    private func badges(for plan: ProProductID.Plan) -> [String] {
        switch plan {
        case .yearly:
            var result: [String] = []
            if let saving = yearlySaving() {
                result.append(AppLanguage.text("省 \(saving)%", "Save \(saving)%"))
            }
            if let days = store.trialDays[.yearly] {
                result.append(String(localized: "\(days) 天免费试用"))
            }
            return result
        case .monthly:
            return []
        case .lifetime:
            return [String(localized: "早鸟价")]
        }
    }

    private func yearlySaving() -> Int? {
        guard let yearly = store.numericPrices[.yearly],
              let monthly = store.numericPrices[.monthly] else { return nil }
        return ProProductID.yearlySavingPercent(yearlyPrice: yearly, monthlyPrice: monthly)
    }

    private func planNote(_ plan: ProProductID.Plan) -> String {
        switch plan {
        case .yearly:
            return store.trialDays[.yearly].map { _ in String(localized: "试用结束后按年续费，可随时取消") }
                ?? String(localized: "按年续费，可随时取消")
        case .monthly:
            return String(localized: "先按月试试，随时可以停")
        case .lifetime:
            return String(localized: "一次付清，不再续费")
        }
    }

    func priceText(_ plan: ProProductID.Plan) -> String {
        store.displayPrices[plan] ?? "—"
    }

    private func unitText(_ plan: ProProductID.Plan) -> String {
        switch plan {
        case .yearly: String(localized: "每年")
        case .monthly: String(localized: "每月")
        case .lifetime: String(localized: "一次")
        }
    }
}
