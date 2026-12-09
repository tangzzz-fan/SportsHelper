import Foundation
import WatchConnectivity
import DongKeCore
import os

private let watchLog = Logger(subsystem: "app.dongke.ios", category: "watch-sync")

/// iPhone → Watch 的当前活动出口。
///
/// 载荷是 `WatchActivity`（idle / workout / microDose），不再只是训练快照：
/// 快照只能被覆盖、不能被清空，于是手表会把上一节的终态一直挂着。
///
/// 另外它替手机留一份训练上下文（`WatchContextStore`）——会话结束时会删断点，
/// 而 Watch 的日志常在结束之后才送达，没有这份缓存就还原不出会话。
final class WatchSyncService: NSObject, WCSessionDelegate, @unchecked Sendable {
    static let shared = WatchSyncService()

    private let session: WCSession?
    private let lock = NSLock()
    private var latestActivity: Data?
    private var latestPlanRevision: Int?
    /// 最近一次推给手表的训练上下文。权益刚变成 Pro 时用它把被拦下的那一节补推回去。
    private var latestWorkout: WatchContext?

    private override init() {
        session = WCSession.isSupported() ? WCSession.default : nil
        super.init()
        session?.delegate = self
    }

    func activate() {
        guard let session, session.activationState != .activated else { return }
        session.activate()
    }

    /// 训练上下文：存一份给会话还原用，同时让手表显示训练页。
    ///
    /// 这里同时是腕上跟练的门禁：每推进一组都会走一次，所以按 `sessionId` 记账，
    /// 同一节只在第一次扣额度。额度用完只影响手表，iPhone 端的训练本体零打断。
    @MainActor
    func send(_ context: WatchContext) {
        try? WatchContextStore.shared.save(context)
        lock.lock()
        latestWorkout = context
        lock.unlock()
        guard admitOnWatch(context) else {
            send(.proRequired(at: Date()))
            return
        }
        send(.workout(context))
    }

    /// 训练结束：上下文只留在手机（Watch 的日志常在结束之后才到，会话还原要用），
    /// 手表那边回待机，不要停在一句「训练已结束」上。
    func endWorkout(_ context: WatchContext) {
        try? WatchContextStore.shared.save(context)
        lock.lock()
        latestWorkout = nil
        lock.unlock()
        send(.idle)
    }

    @MainActor
    private func admitOnWatch(_ context: WatchContext) -> Bool {
        let sessionID = context.checkpoint.sessionId.uuidString
        switch WatchSyncGate.evaluate(
            sessionID: sessionID,
            tier: StoreKitService.shared.tier,
            ledger: FreeUsageStore.shared.ledger
        ) {
        case .requiresPro:
            watchLog.notice("watch sync blocked: quota used up")
            return false
        case .admitted(let consumesQuota):
            if consumesQuota {
                FreeUsageStore.shared.recordWatchSync(sessionID: sessionID)
            }
            return true
        }
    }

    /// 刚买成 Pro：把被拦下的那一节立刻补推回去，别让用户盯着升级页等下一组。
    @MainActor
    func republishLastWorkout() {
        lock.lock()
        let context = latestWorkout
        lock.unlock()
        guard let context else { return }
        send(context)
    }

    func send(_ activity: WatchActivity) {
        guard let data = try? JSONEncoder().encode(activity) else { return }
        lock.lock()
        latestActivity = data
        lock.unlock()
        push()
    }

    /// 微剂量做完或中途关掉。还有今天进行中的训练就回到训练页，否则待机；
    /// 判据走 Core 的纯函数，别在 App 层另写一份。
    func endMicroDose(now: Date = Date()) {
        let cached = try? WatchContextStore.shared.load()
        send(WatchActivityResolver.afterLocalActivity(cached: cached, now: now))
    }

    /// 计划 revision 变化时单独下发。applicationContext 只保留 planRevision 也没关系：
    /// Watch 的上下文在本地磁盘，收不到 activity 时继续用缓存。
    func setPlanRevision(_ revision: Int) {
        lock.lock()
        let changed = latestPlanRevision != revision
        latestPlanRevision = revision
        lock.unlock()
        guard changed else { return }
        push()
    }

    private nonisolated func push() {
        guard let session, session.activationState == .activated else { return }
        lock.lock()
        let activity = latestActivity
        let revision = latestPlanRevision
        lock.unlock()

        var payload: [String: Any] = [:]
        if let activity {
            payload[WatchSyncKey.activity] = activity
        }
        if let revision {
            payload[WatchSyncKey.planRevision] = revision
        }
        guard !payload.isEmpty else { return }

        do {
            try session.updateApplicationContext(payload)
            watchLog.debug("watch sync sent revision=\(revision ?? -1) bytes=\(activity?.count ?? 0)")
        } catch {
            watchLog.error("watch sync send failed: \(String(describing: error), privacy: .public)")
        }
    }

    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        guard activationState == .activated else { return }
        push()
    }

    nonisolated func session(
        _ session: WCSession,
        didReceiveUserInfo userInfo: [String: Any] = [:]
    ) {
        if let intent = Self.decodeIntent(userInfo[WatchSyncKey.intent]) {
            // 排队送达的路径没有回执通道，手表那边靠「上下文变了」或 8 秒超时收场。
            Task { @MainActor in
                WatchIntentInbox.shared.handle(intent)
            }
            return
        }
        guard let data = userInfo[WatchSyncKey.log] as? Data,
              let entry = try? JSONDecoder().decode(PendingSetLog.self, from: data)
        else {
            return
        }
        do {
            try AppGroupsStore.live.appendPendingLog(
                entry.log,
                sourceDevice: entry.sourceDevice,
                at: entry.timestamp
            )
            watchLog.debug("watch log received set=\(entry.log.setIndex)")
            Task { @MainActor in
                WatchLogInbox.shared.drain()
            }
        } catch {
            watchLog.error("watch log store failed: \(String(describing: error), privacy: .public)")
        }
    }

    /// 手表就在附近时走这条：有回执，等待态能立刻结束。
    nonisolated func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        guard let intent = Self.decodeIntent(message[WatchSyncKey.intent]) else { return }
        // WCSession 的回调签名没有并发标注，回执要在主 actor 上构造完再发出去。
        nonisolated(unsafe) let reply = replyHandler
        Task { @MainActor in
            let ack = WatchIntentInbox.shared.handle(intent)
            guard let data = try? JSONEncoder().encode(ack) else { return }
            reply([WatchSyncKey.intentAck: data])
        }
    }

    private nonisolated static func decodeIntent(_ raw: Any?) -> WatchIntent? {
        guard let data = raw as? Data else { return nil }
        return try? JSONDecoder().decode(WatchIntent.self, from: data)
    }

    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
}
