import Foundation
import DongKeCore

extension WorkoutSession {
    func finish(now: Date) {
        guard finishedAt == nil else { return }
        finishedAt = now
        narrative = buildNarrative()
        persist(finishedAt: now)
        saveCheckpoint(now: now)
        voice?.finished(completedSets: completedSets, extraSets: ledger.extraSets)
    }

    private func buildNarrative() -> String? {
        guard let day, let setLogStore else { return nil }
        let ids = Array(Set(day.blocks.flatMap(\.items).map(\.catalogId)))
        let history = setLogStore.logs(forCatalogIds: ids, before: startedAt)
        return SessionNarrative.headline(
            logs: logs,
            history: history,
            recap: recap,
            language: AppLanguage.current
        )
    }

    func appendLog(_ log: SetLog, now: Date) {
        logs.append(log)
        setLogStore?.add(log)
        persist()
        saveCheckpoint(now: now)
    }

    /// `persist == false` 时只广播、不写断点。
    ///
    /// 进训练页时用这个：广播是必须的（Watch 要立刻知道 iPhone 上开练了），
    /// 但一组都没做的会话不该占住单槽断点——否则用户点「开始」又退出来，
    /// 今日页会显示「上次训练没做完 · 停在第 1 步」。
    func saveCheckpoint(now: Date = Date(), persist: Bool = true) {
        syncRestNotification()
        guard finishedAt == nil else {
            checkpointStore?.clear()
            try? CheckpointStore.shared.remove(sessionId: id)
            broadcastWatchContext(snapshot(now: now, status: .completed))
            return
        }
        let checkpoint = snapshot(now: now)
        if persist {
            checkpointStore?.save(checkpoint)
            // App Group 里的副本给另一台设备续练用。没有 entitlement 或不在 App 进程里时
            // 取不到容器，这里静默降级——本地断点续练不受影响。
            try? CheckpointStore.shared.save(checkpoint)
        }
        broadcastWatchContext(checkpoint)
    }

    func snapshot(
        now: Date = Date(),
        status: WorkoutCheckpoint.WorkoutStatus = .inProgress
    ) -> WorkoutCheckpoint {
        var restEndsAt: Date?
        var restTotal = 0
        if case let .running(endAt, total) = rest {
            restEndsAt = endAt
            restTotal = total
        }
        return WorkoutCheckpoint(
            sessionId: id,
            dayIndex: dayIndex,
            stepIndex: stepIndex,
            totalSteps: script.count,
            startedAt: startedAt,
            updatedAt: now,
            restEndsAt: restEndsAt,
            restTotalSeconds: restTotal,
            logs: logs,
            steps: script,
            revision: plan.revision,
            status: status
        )
    }

    private func broadcastWatchContext(_ checkpoint: WorkoutCheckpoint) {
        guard let context = WatchContext.make(checkpoint: checkpoint, plan: plan) else {
            // 没有执行序列（老断点）也要把手表收回待机，否则它会挂着上一节。
            WatchSyncService.shared.send(.idle)
            return
        }
        guard checkpoint.status == .inProgress else {
            WatchSyncService.shared.endWorkout(context)
            return
        }
        WatchSyncService.shared.send(context)
    }

    /// Watch 回传的一组。已存在同一账本键时视为已消费，避免重复落库。
    @discardableResult
    func ingestRemoteLog(_ log: SetLog) -> Bool {
        guard log.sessionId == id, let setLogStore else { return false }
        let key = SetLogKey(log)
        if logs.contains(where: { SetLogKey($0) == key }) {
            return true
        }
        guard setLogStore.addIfAbsent(log) else { return false }
        logs.append(log)
        persist()
        saveCheckpoint()
        return true
    }

    func persist(finishedAt: Date? = nil) {
        store?.upsert(
            id: id,
            title: kind == .short ? String(localized: "\(sessionTitle) · 短版") : sessionTitle,
            plannedSets: plannedSets,
            completedSets: completedSets,
            startedAt: startedAt,
            finishedAt: finishedAt,
            planDate: planDate,
            origin: origin
        )
    }

    func beginRestIfNeeded(seconds: Int, kicker: String, now: Date) {
        if case .finished? = nextStep {
            advance()
            return
        }
        guard seconds > 0 else {
            advance()
            return
        }
        startRest(seconds: seconds, kicker: kicker, now: now)
    }

    var nextStep: FlowStep? {
        stepIndex + 1 < script.count ? script[stepIndex + 1] : nil
    }

    func startRest(seconds: Int, kicker: String, now: Date) {
        restKicker = kicker
        var effects: [RestEffect] = []
        rest = RestTimerStateMachine.reduce(rest, .start(seconds: seconds, now: now), &effects)
        resetSetTimer()
        saveCheckpoint(now: now)
        voice?.restStarted(seconds: seconds, at: stepIndex)
    }

    func syncRestNotification() {
        guard let restNotifications else { return }
        if case let .running(endAt, _) = rest {
            restNotifications.scheduleRestEnd(
                dayIndex: dayIndex,
                sessionId: id,
                endsAt: endAt,
                nextTitle: restKicker
            )
        } else {
            restNotifications.cancelRestEnd()
        }
    }

    func advance(silent: Bool = false) {
        rest = .idle
        recordCelebration = nil
        guard stepIndex + 1 < script.count else {
            saveCheckpoint()
            return
        }
        stepIndex += 1
        autoStartRestIfBreak(now: Date())
        syncSetTimer()
        saveCheckpoint()
        voice?.stepChanged(to: stepIndex, silent: silent)
    }

    func syncSetTimer(now: Date = Date()) {
        setTimer.sync(step: currentStep, stepIndex: stepIndex, isResting: isResting, now: now)
    }

    func resetSetTimer() {
        setTimer.reset()
    }

    func autoStartRestIfBreak(now: Date) {
        switch currentStep {
        case let .roundBreak(seconds)?:
            startRest(seconds: seconds, kicker: String(localized: "回合休息"), now: now)
        case let .blockBreak(seconds, nextTitle)?:
            startRest(seconds: seconds, kicker: String(localized: "下一项 · \(nextTitle)"), now: now)
        case .finished?:
            finish(now: now)
        default:
            break
        }
    }
}
