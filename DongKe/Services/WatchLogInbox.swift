import Foundation
import DongKeCore

/// iPhone 侧的 Watch 日志入口。原则：**先进 SwiftData，再清 App Group**。
///
/// 三种落点：有同 id 的活跃会话 → 交给会话账本；没有活跃会话但有会话实体 → 补日志；
/// 两者都没有 → 先用缓存的上下文补出会话事实再落日志。
@MainActor
final class WatchLogInbox {
    static let shared = WatchLogInbox()

    weak var session: WorkoutSession?
    weak var setLogStore: SetLogStore?
    weak var sessionStore: SessionStore?

    private let store = AppGroupsStore.live
    private(set) var lastIngestedCount = 0

    func drain() {
        guard let entries = try? store.readPendingLogs(), !entries.isEmpty else {
            return
        }

        var consumed: [PendingSetLog] = []
        for (sessionId, group) in Dictionary(grouping: entries, by: { $0.log.sessionId }) {
            if let session, session.id == sessionId {
                for entry in group {
                    if session.ingestRemoteLog(entry.log) { consumed.append(entry) }
                }
                continue
            }
            syncRecoveredSession(sessionId: sessionId, incoming: group.map(\.log))
            guard let setLogStore else { continue }
            for entry in group where setLogStore.addIfAbsent(entry.log) {
                consumed.append(entry)
            }
        }

        guard !consumed.isEmpty else { return }
        try? store.removePendingLogs { consumed.contains($0) }
        lastIngestedCount += consumed.count
    }

    /// Watch 是**一条一条**发日志的，所以每次收包都要按「已到的全部」重算一遍；
    /// 只补一次会让会话永久停在第一组，完成率永远不到 100%，训练天也就不涨。
    private func syncRecoveredSession(sessionId: UUID, incoming: [SetLog]) {
        guard let sessionStore, let setLogStore else { return }
        guard let context = try? WatchContextStore.shared.load() else { return }
        let existing = setLogStore.logs(for: sessionId)
        guard let recovered = SessionRecovery.recover(context: context, logs: existing + incoming) else {
            return
        }
        // 已存在的会话可能是 iPhone 自己起的：来源不改，只把组数对齐。
        sessionStore.upsert(
            id: recovered.sessionId,
            title: recovered.title,
            plannedSets: recovered.plannedSets,
            completedSets: recovered.completedSets,
            startedAt: recovered.startedAt,
            finishedAt: recovered.finishedAt,
            origin: sessionStore.contains(id: sessionId) ? nil : .watch
        )
    }
}
