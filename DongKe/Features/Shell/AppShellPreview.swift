import Foundation
import DongKeCore

#if DEBUG
/// `DK_PREVIEW` 的截图与校对入口。
///
/// 单独一个文件是为了让 `AppShell` 别再往上涨——它已经贴着 500 行门禁了，
/// 而这块是纯调试代码，跟着发布版一起被 `#if DEBUG` 剥掉。
enum AppShellPreview {
    struct Configuration {
        var session: WorkoutSession?
        var tab: AppShell.Tab?
    }

    @MainActor
    static func make() -> Configuration? {
        let preview = ProcessInfo.processInfo.environment["DK_PREVIEW"] ?? ""
        guard !preview.isEmpty else { return nil }

        var dayIndex = SampleData.trainingDayIndex(for: Date())
        if ProcessInfo.processInfo.environment["DK_WORKOUT_LOAD"] == "1",
           let loadedDay = SampleData.plan.days.first(where: { day in
               day.blocks.flatMap(\.items).contains {
                   $0.load.type != .bodyweight && $0.load.value > 0
               }
           })?.dayIndex {
            // 负重动作不一定落在「今天」那一节，UI 测试要一个确定的起点。
            dayIndex = loadedDay
        }

        switch preview {
        case "workout", "swap":
            let active = WorkoutSession(plan: SampleData.plan, dayIndex: dayIndex)
            if ProcessInfo.processInfo.environment["DK_WORKOUT_LOAD"] == "1" {
                active.stepIndex = firstLoadedStepIndex(in: active) ?? active.stepIndex
            }
            if ProcessInfo.processInfo.environment["DK_SWAP_FIRST"] == "1",
               let entry = active.swapCandidates(available: [.bodyweight]).first {
                // 预览用：换掉第一个动作，用来校对换完之后那一页。
                active.swapCurrent(with: entry)
            }
            return Configuration(session: active, tab: nil)
        case "plan":
            return Configuration(session: nil, tab: .plan)
        case "history":
            return Configuration(session: nil, tab: .history)
        case "library", "import", "detail", "myexercise", "adjust":
            return Configuration(session: nil, tab: .plan)
        case "summary":
            let active = WorkoutSession(
                plan: SampleData.plan,
                dayIndex: dayIndex,
                startedAt: Date().addingTimeInterval(-28 * 60)
            )
            // 11/12 组：完成率 92%，其中有 1 组是降阶。
            // 只做 5 组的话总结页是 42%，商店截图里像练砸了。
            for _ in 0..<10 {
                active.completeSet()
                active.skipRest()
            }
            active.downgradeSet()
            active.skipRest()
            active.endWorkout()
            // 预览里没有日志库，破纪录算不出来；给一句固定文案，用来校对结束页的排版。
            active.narrative = AppLanguage.text("深蹲 10kg 做了 12 个，比上次多 2 个", "Squat 10 kg for 12 reps, up 2 from last time")
            return Configuration(session: active, tab: nil)
        case "rest":
            let active = WorkoutSession(plan: SampleData.plan, dayIndex: dayIndex)
            active.completeSet()
            // 预览里没有日志库，破纪录判定不会触发；给一张固定的庆祝文案，用来校对休息面板的排版。
            active.recordCelebration = AppLanguage.text("深蹲最高纪录 13 个", "Squat best is 13 reps")
            return Configuration(session: active, tab: nil)
        default:
            return nil
        }
    }

    /// 走查用：模拟「这一节全在 Watch 上记完、iPhone 没进过训练页」——
    /// 写一份上下文缓存 + 待发日志，随后由 `WatchLogInbox.drain()` 正常补会话。
    ///
    /// - `=1` 整节一次到齐；
    /// - `=partial` 只到前两组（Watch 是一条一条发的，先验「会话只有一组时不该定死」）；
    /// - `=rest` 补上其余各组，验「后续日志会把会话推到 100%」。
    ///
    /// 会话固定 id，重复跑不会多造一条会话。
    @MainActor
    static func seedWatchLogsIfRequested(plan: WorkoutPlan) {
        let mode = ProcessInfo.processInfo.environment["DK_SEED_WATCH_LOGS"] ?? ""
        guard ["1", "partial", "rest"].contains(mode) else { return }
        guard let day = plan.days.first(where: { !$0.isRestDay }) else { return }
        let flow = WorkoutFlowModel(plan: plan, dayIndex: day.dayIndex)
        let now = Date()
        // 放在昨天：验收时「训练天 / 连续」才有一个干净的对照——
        // 今天本来就可能有别的会话，看不出涨没涨。
        let startedAt = now.addingTimeInterval(-24 * 3600 - 600)
        let checkpoint = WorkoutCheckpoint(
            sessionId: seedSessionId,
            dayIndex: day.dayIndex,
            stepIndex: 0,
            totalSteps: flow.steps.count,
            startedAt: startedAt,
            updatedAt: now,
            steps: flow.steps,
            revision: plan.revision
        )
        guard let context = WatchContext.make(checkpoint: checkpoint, plan: plan) else { return }
        try? WatchContextStore.shared.save(context)

        var sets: [(Int, FlowStep)] = []
        for (offset, step) in flow.steps.enumerated() {
            if case .set = step { sets.append((offset, step)) }
        }
        let selected: [(Int, FlowStep)]
        switch mode {
        case "partial": selected = Array(sets.prefix(2))
        case "rest": selected = Array(sets.dropFirst(2))
        default: selected = sets
        }

        for (offset, step) in selected {
            guard case let .set(prescriptionId, setIndex, target, _) = step else { continue }
            let log = SetLog(
                sessionId: seedSessionId,
                prescriptionId: prescriptionId,
                catalogId: context.exercise(for: prescriptionId)?.catalogId,
                targetType: target.type,
                setIndex: setIndex,
                status: .done,
                plannedValue: target.value,
                actualValue: target.value,
                completedAt: startedAt.addingTimeInterval(TimeInterval(540 + offset * 45))
            )
            try? AppGroupsStore.live.appendPendingLog(log, sourceDevice: .watch, at: now)
        }
    }

    private static let seedSessionId = UUID(uuidString: "00000000-0000-4000-8000-00000000D00C")!

    /// UI 测试用：跳到第一个负重动作，省掉「先做几组自重」的点击。
    @MainActor
    private static func firstLoadedStepIndex(in session: WorkoutSession) -> Int? {
        let items = session.day?.blocks.flatMap(\.items) ?? []
        let loads = Dictionary(uniqueKeysWithValues: items.map { ($0.itemId, $0.load) })
        return session.script.firstIndex { step in
            guard case let .set(id, _, _, _) = step, let load = loads[id] else { return false }
            return load.type != .bodyweight && load.value > 0
        }
    }
}
#endif
