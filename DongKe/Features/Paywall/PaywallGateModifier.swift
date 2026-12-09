import SwiftUI
import DongKeCore

/// 付费墙怎么收场。付费墙自己说不出来，得由它自己的按钮告诉我们：
/// 用户是买成了、恢复了，还是干脆关掉了。
enum PaywallOutcome {
    case purchased
    case restored
    case dismissed
}

/// 「判定 → 拦下 → 弹付费墙 → 买完接着做」的公共部分。
///
/// 四个入口（导入、回看记录、减载、腕上跟练之外的三处）只写自己的业务动作，
/// 弹层与续接只在这里写一次；各写一遍的做法会让「买完要不要再点一次」在四条路上不一致。
struct PaywallGateModifier: ViewModifier {
    @Binding var gate: PaywallGate
    /// 放行、或买成之后要接着做完的那次操作。
    var onGranted: (ProFeature) -> Void

    @Environment(StoreKitService.self) private var store
    @State private var showing: Presentation?

    private struct Presentation: Identifiable {
        let id = UUID()
        let feature: ProFeature?
    }

    func body(content: Content) -> some View {
        content
            .onChange(of: gate.presentedFeature) { _, feature in
                guard let feature else { return }
                showing = Presentation(feature: feature)
            }
            .sheet(item: $showing, onDismiss: handleSwipeDown) { presentation in
                PaywallSheet(feature: presentation.feature) { outcome in
                    settle(outcome)
                }
            }
    }

    private func settle(_ outcome: PaywallOutcome) {
        showing = nil
        switch outcome {
        case .dismissed:
            gate.cancel()
        case .purchased, .restored:
            guard let resumed = gate.settle(tier: store.tier) else { return }
            // 等弹层退干净再续接：立刻 push 下一页或改开关，会被正在退场的 sheet 吃掉。
            // 延时之后重新看一次权益：这期间权益被撤销时就不该替用户继续。
            Task {
                try? await Task.sleep(for: .milliseconds(320))
                guard case .pro = store.tier else { return }
                onGranted(resumed)
            }
        }
    }

    /// 从系统手势往下拖走时不会走按钮，「放弃这次操作」只能在这里补。
    private func handleSwipeDown() {
        guard showing != nil else { return }
        showing = nil
        LocalCounters.shared.increment(.paywallDismissed)
        gate.cancel()
    }
}

extension View {
    func paywallGate(_ gate: Binding<PaywallGate>, onGranted: @escaping (ProFeature) -> Void) -> some View {
        modifier(PaywallGateModifier(gate: gate, onGranted: onGranted))
    }
}
