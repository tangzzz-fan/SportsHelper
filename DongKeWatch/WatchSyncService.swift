import Foundation
import Observation
import WatchConnectivity
import DongKeCore

@MainActor
@Observable
final class WatchActivityModel {
    static let shared = WatchActivityModel()

    /// 当前活动。`idle` 是正常态：今天没练、刚练完、微剂量做完，都落在这里。
    private(set) var activity: WatchActivity?
    private(set) var planRevision: Int?

    var context: WatchContext? {
        activity?.workoutContext
    }

    func loadFromCache() {
        #if DEBUG
        // 走查由 `DK_WATCH_DEMO` 定画面，缓存不能抢在前面。
        if WatchDemo.isRequested { return }
        #endif
        if let cached = try? AppGroupsStore.live.loadWatchActivity() {
            activity = cached
            return
        }
        // 升级路径：老版本只存过 watch-context.json。
        if let legacy = try? WatchContextStore.shared.load() {
            activity = .workout(legacy)
        }
    }

    func update(_ activity: WatchActivity) {
        self.activity = activity
        try? AppGroupsStore.live.saveWatchActivity(activity)
    }

    func updatePlanRevision(_ revision: Int) {
        planRevision = revision
    }
}

final class WatchSyncService: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = WatchSyncService()

    private let pendingQueue = PendingLogQueue(store: .live)

    private override init() {
        super.init()
        WCSession.default.delegate = self
    }

    func activate() {
        #if DEBUG
        // 走查模式不接手机：激活回调会拿旧快照把走查画面盖掉。
        if WatchDemo.isRequested { return }
        #endif
        guard WCSession.default.activationState != .activated else { return }
        WCSession.default.activate()
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        guard activationState == .activated else { return }
        apply(session.receivedApplicationContext)
        // 冷启动就把积压补发出去：用户很可能上次是在断连状态下练完、
        // 锁屏、再也没打开过 Watch App，那一组日志一直躺在 outbox 里。
        let queue = pendingQueue
        Task {
            _ = await queue.flush(using: WatchLogSender(), now: Date())
        }
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveApplicationContext applicationContext: [String: Any]
    ) {
        apply(applicationContext)
    }

    /// 系统接手组日志之后的最终结果。
    ///
    /// `transferUserInfo` 的返回值只说明「已交给系统排队」，真正的成败在这里。
    /// 失败时必须把 payload 原样放回队列——`flush` 那时已经把这条从 outbox 删了，
    /// 不补回去这条日志就永久消失了（用户手上是「已同步」，iPhone 上什么都没有）。
    /// 成功不用做事：iPhone 侧 `addIfAbsent` 已经落库。
    nonisolated func session(
        _ session: WCSession,
        didFinish userInfoTransfer: WCSessionUserInfoTransfer,
        error: Error?
    ) {
        guard error != nil,
              let data = userInfoTransfer.userInfo[WatchSyncKey.log] as? Data,
              let entry = try? JSONDecoder().decode(PendingSetLog.self, from: data)
        else { return }

        let queue = pendingQueue
        Task {
            try? await queue.requeue(entry)
            _ = await queue.flush(using: WatchLogSender(), now: Date())
        }
    }

    private nonisolated func apply(_ payload: [String: Any]) {
        let decoded: WatchActivity? = {
            if let data = payload[WatchSyncKey.activity] as? Data {
                return try? JSONDecoder().decode(WatchActivity.self, from: data)
            }
            // 老版本手机只发 context。升级瞬间两边版本可能不一致。
            if let data = payload[WatchSyncKey.context] as? Data {
                return WatchActivity.legacyContext(data)
            }
            return nil
        }()
        let revision = (payload[WatchSyncKey.planRevision] as? Int)
            ?? (payload[WatchSyncKey.planRevision] as? NSNumber)?.intValue

        guard decoded != nil || revision != nil else { return }
        Task { @MainActor in
            if let decoded {
                WatchActivityModel.shared.update(decoded)
            }
            if let revision {
                WatchActivityModel.shared.updatePlanRevision(revision)
            }
        }
    }
}
