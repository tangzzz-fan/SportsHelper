import SwiftUI
import UIKit
import DongKeCore

/// 回执预览：先给全文，用户可以直接删掉不想外发的行，再复制。
/// 出口只有剪贴板，不联网。
struct ReceiptSheet: View {
    @State private var editable: String
    @Environment(\.dismiss) private var dismiss
    @Environment(StoreKitService.self) private var store
    @Environment(FreeUsageStore.self) private var usage
    @State private var gate = PaywallGate()

    init(text: String) {
        _editable = State(initialValue: text)
    }

    var body: some View {
        NavigationStack {
            TextEditor(text: $editable)
                .font(.system(.footnote, design: .monospaced))
                .padding(.horizontal, 8)
                .navigationTitle("训练回执")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("取消") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("复制") {
                            guard gate.admit(
                                .trainingReceipt,
                                tier: store.tier,
                                usage: usage.snapshot
                            ) else { return }
                            copy()
                        }
                        .accessibilityIdentifier(A11y.Summary.receiptCopy)
                    }
                }
        }
        // 买成后接着复制：用户已经看过全文，不该再走一遍关闭再点。
        .paywallGate($gate) { _ in copy() }
        .onAppear {
            LocalCounters.shared.increment(.receiptViewed)
        }
    }

    private func copy() {
        UIPasteboard.general.string = editable
        usage.recordReceiptCopy()
        LocalCounters.shared.increment(.receiptCopied)
        dismiss()
    }
}
