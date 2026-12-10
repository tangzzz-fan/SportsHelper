import SwiftUI
import DongKeCore

struct ProSettingsCard: View {
    @Environment(StoreKitService.self) private var store
    @Environment(\.colorScheme) private var colorScheme

    @State private var showPaywall = false
    @State private var showManageSubscriptions = false
    @State private var notice: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: Icons.pro)
                    .font(.system(size: 17, weight: .regular))
                    .foregroundStyle(Theme.accent(for: colorScheme))
                    .frame(width: 38, height: 38)
                    .background(Theme.accent(for: colorScheme).opacity(0.12), in: RoundedRectangle(cornerRadius: Theme.Radius.control))
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text(title)
                            .font(Typography.cardTitle)
                        if let tag = sourceTag {
                            Text(tag)
                                .font(Typography.capsLabel)
                                .foregroundStyle(Theme.accent(for: colorScheme))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Theme.accent(for: colorScheme).opacity(0.12), in: Capsule())
                        }
                    }
                    Text(subtitle)
                        .font(Typography.meta)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }

            actions

            if let notice {
                Text(notice)
                    .font(Typography.micro)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .glassSurface(radius: Theme.Radius.card)
        .accessibilityIdentifier(A11y.Settings.proCard)
        .sheet(isPresented: $showPaywall) {
            PaywallSheet(feature: nil)
        }
        .dongKeManageSubscriptions(isPresented: $showManageSubscriptions)
    }

    private var isPro: Bool {
        if case .pro = store.tier { return true }
        return false
    }

    private var title: String {
        isPro ? String(localized: "动刻 Pro 已生效") : String(localized: "动刻 Pro")
    }

    private var subtitle: String {
        if isPro {
            return String(localized: "无限 AI 导入、腕上跟练、训练回执与自动减载都已解锁。")
        }
        return String(localized: "无限 AI 导入、Watch 跟练、训练回执与自动减载。免费的本地排课与逐组跟练一直可用。")
    }

    private var sourceTag: String? {
        guard case .pro(let source) = store.tier else { return nil }
        return source == .lifetime ? String(localized: "终身") : String(localized: "订阅")
    }

    @ViewBuilder
    private var actions: some View {
        if isPro {
            Button {
                showManageSubscriptions = true
            } label: {
                HStack {
                    Text("管理订阅")
                        .font(Typography.buttonLabel)
                    Spacer(minLength: 0)
                    Image(systemName: Icons.disclosure)
                        .font(Typography.meta)
                        .foregroundStyle(.tertiary)
                }
                .foregroundStyle(Theme.accent(for: colorScheme))
                .frame(maxWidth: .infinity, minHeight: 44)
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier(A11y.Settings.proManage)
        } else {
            HStack(spacing: 10) {
                Button {
                    showPaywall = true
                } label: {
                    Text("升级 Pro")
                        .font(Typography.buttonLabel)
                        .foregroundStyle(Theme.callToActionInk(for: colorScheme))
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.plain)
                .background(Theme.accent(for: colorScheme), in: RoundedRectangle(cornerRadius: Theme.Radius.control))
                .accessibilityIdentifier(A11y.Settings.proUpgrade)

                Button {
                    Task { await restore() }
                } label: {
                    Text("恢复购买")
                        .font(Typography.rowTitle)
                        .frame(minWidth: 88, minHeight: 44)
                }
                .buttonStyle(.plain)
                .overlay {
                    RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                        .stroke(Theme.Glass.stroke(colorScheme), lineWidth: 1)
                }
                .accessibilityIdentifier(A11y.Settings.proRestore)
            }
        }
    }

    private func restore() async {
        notice = nil
        do {
            try await store.restore()
            if case .pro = store.tier {
                notice = String(localized: "已恢复购买。")
            } else {
                notice = String(localized: "这个 Apple ID 下没有可恢复的动刻 Pro。")
            }
        } catch {
            notice = (error as? LocalizedError)?.errorDescription ?? String(localized: "恢复失败，请稍后再试。")
        }
    }
}
