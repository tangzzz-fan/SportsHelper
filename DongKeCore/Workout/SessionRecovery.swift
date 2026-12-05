import Foundation

/// 会话事实的补写：某一节的所有组都在 Watch 上记过时，iPhone 侧只有 `SetLog`、
/// 没有 `SessionEntity`——`WorkoutSession.persist()` 只在记组与结束时调用，
/// 会话开始那一刻不落账。于是记录页「本周有效组」涨了，「训练天」不动。
///
/// 这里用 App Group 里缓存的 `WatchContext` 反推那条会话。**分母不知道就不造**：
/// 宁可训练天少计一次，也不凭空写一个 100% 完成率。
///
/// 分母不能直接数 `steps` 里的 `.set`——`addExtraSet` 会往执行序列里插额外组
/// （`setIndex` 大于计划组数），数进去等于把额外组算进完成率分母，违反 ADR-0006。
public enum SessionRecovery {
    public struct RecoveredSession: Equatable, Sendable {
        public var sessionId: UUID
        public var title: String
        public var plannedSets: Int
        public var completedSets: Int
        public var startedAt: Date
        /// 只有规定组全记完才算结束；没做完的会话没有结束时间。
        public var finishedAt: Date?

        public init(
            sessionId: UUID,
            title: String,
            plannedSets: Int,
            completedSets: Int,
            startedAt: Date,
            finishedAt: Date?
        ) {
            self.sessionId = sessionId
            self.title = title
            self.plannedSets = plannedSets
            self.completedSets = completedSets
            self.startedAt = startedAt
            self.finishedAt = finishedAt
        }
    }

    /// 上下文必须正好属于这批日志的会话，且带执行序列（短版会话的分母只能从
    /// 它自己的序列数出来，不能拿整节的计划顶替）。日志跨会话时返回 nil——
    /// 两个会话的组不能记到同一个分母上。
    public static func recover(context: WatchContext?, logs: [SetLog]) -> RecoveredSession? {
        guard let first = logs.first else { return nil }
        let sessionId = first.sessionId
        guard logs.allSatisfy({ $0.sessionId == sessionId }) else { return nil }
        guard let context, context.checkpoint.sessionId == sessionId,
              let steps = context.checkpoint.steps
        else {
            return nil
        }
        let plannedSets = prescribedSetCount(in: steps, exercises: context.exercises)
        guard plannedSets > 0 else { return nil }

        let ledger = SessionLedger(prescribedSets: plannedSets, logs: logs)
        let prescribedLogs = logs.filter { $0.origin == .prescribed }
        return RecoveredSession(
            sessionId: sessionId,
            title: context.dayTitle,
            plannedSets: plannedSets,
            completedSets: ledger.completedSets,
            startedAt: context.checkpoint.startedAt,
            finishedAt: ledger.isComplete ? prescribedLogs.map(\.completedAt).max() : nil
        )
    }

    /// 计划内的组数。额外组的 `setIndex` 大于计划组数，据此排除；
    /// 动作表里查不到的动作按「计划内」处理，宁可多算一组也不把真做过的组丢掉。
    private static func prescribedSetCount(
        in steps: [FlowStep],
        exercises: [String: WatchExerciseInfo]
    ) -> Int {
        steps.reduce(into: 0) { count, step in
            guard case let .set(prescriptionId, setIndex, _, _) = step else { return }
            let planned = exercises[prescriptionId]?.setCount ?? Int.max
            if setIndex <= planned { count += 1 }
        }
    }
}
