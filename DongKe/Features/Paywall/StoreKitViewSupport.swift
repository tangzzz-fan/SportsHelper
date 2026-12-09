import SwiftUI
import StoreKit

/// 视图层唯一 `import StoreKit` 的地方：两个系统面板包成本项目的命名。
/// 业务与交易仍然只有 `StoreKitService` 一个出口，`Services/` 不碰 SwiftUI。
extension View {
    func dongKeOfferCodeRedemption(isPresented: Binding<Bool>) -> some View {
        offerCodeRedemption(isPresented: isPresented)
    }

    func dongKeManageSubscriptions(isPresented: Binding<Bool>) -> some View {
        manageSubscriptionsSheet(isPresented: isPresented)
    }
}
