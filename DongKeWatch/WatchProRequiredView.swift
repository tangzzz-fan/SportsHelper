import SwiftUI
import DongKeCore

/// 免费额度用完时手表上看到的东西。
///
/// 不说「失败」也不说「错误」：iPhone 那边的训练还在正常进行，这里只是腕上跟练
/// 这一步没被放行。一句话说清怎么解锁，不给按钮——手表上不能发起支付。
struct WatchProRequiredView: View {
    var body: some View {
        VStack(spacing: 8) {
            Text("腕上跟练体验已用完")
                .font(.headline)
                .multilineTextAlignment(.center)
            Text("在 iPhone 上的动刻升级 Pro，每一节都能同步到手表。")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("手机上这一节照常练。")
                .font(.caption2)
                .foregroundStyle(.tertiary)
                .multilineTextAlignment(.center)
        }
        .padding()
    }
}
