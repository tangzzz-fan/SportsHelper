import Foundation
import Testing
@testable import DongKeCore

/// 只有 Watch 记过组的会话，iPhone 侧要能还原出一条会话记录，
/// 否则「本周有效组」涨了、「训练天」不涨。
@Suite("Watch 独有日志的会话还原")
struct SessionRecoveryTests {
    private let sessionId = UUID()

    /// 两个动作、每个各两组，共四组。
    private var steps: [FlowStep] {
        [
            .set(prescriptionId: "p1", setIndex: 1, target: SetTarget(type: .reps, value: 12, perSide: false), restAfterSec: 60),
            .set(prescriptionId: "p1", setIndex: 2, target: SetTarget(type: .reps, value: 12, perSide: false), restAfterSec: 60),
            .set(prescriptionId: "p2", setIndex: 1, target: SetTarget(type: .reps, value: 10, perSide: false), restAfterSec: 60),
            .set(prescriptionId: "p2", setIndex: 2, target: SetTarget(type: .reps, value: 10, perSide: false), restAfterSec: 0),
            .finished,
        ]
    }

    /// 计划给每个动作两组。分母按它算，额外组（setIndex 更大）不算。
    private var exercises: [String: WatchExerciseInfo] {
        [
            "p1": WatchExerciseInfo(catalogId: "squat", name: "深蹲", setCount: 2, targetText: "12 次", restSec: 60),
            "p2": WatchExerciseInfo(catalogId: "row", name: "划船", setCount: 2, targetText: "10 次", restSec: 60),
        ]
    }

    private var startedAt: Date {
        Date(timeIntervalSince1970: 1_800_000_000)
    }

    private func context(
        sessionId: UUID? = nil,
        title: String = "上肢与核心",
        steps: [FlowStep]? = nil,
        exercises: [String: WatchExerciseInfo]? = nil
    ) -> WatchContext {
        WatchContext(
            checkpoint: WorkoutCheckpoint(
                sessionId: sessionId ?? self.sessionId,
                dayIndex: 1,
                stepIndex: 0,
                totalSteps: 5,
                startedAt: startedAt,
                updatedAt: startedAt,
                steps: steps ?? self.steps
            ),
            dayTitle: title,
            exercises: exercises ?? self.exercises
        )
    }

    private func log(
        prescriptionId: String = "p1",
        setIndex: Int = 1,
        status: SetStatus = .done,
        origin: SetOrigin = .prescribed,
        minutesAfter: Double = 5,
        sessionId: UUID? = nil
    ) -> SetLog {
        SetLog(
            sessionId: sessionId ?? self.sessionId,
            prescriptionId: prescriptionId,
            setIndex: setIndex,
            status: status,
            plannedValue: 12,
            actualValue: 12,
            completedAt: startedAt.addingTimeInterval(minutesAfter * 60),
            origin: origin
        )
    }

    @Test("上下文属于这批日志：标题、分母、已完成、开始时间都对得上")
    func recoversFromMatchingContext() throws {
        let recovered = try #require(
            SessionRecovery.recover(
                context: context(),
                logs: [log(setIndex: 1), log(setIndex: 2, minutesAfter: 8)]
            )
        )
        #expect(recovered.sessionId == sessionId)
        #expect(recovered.title == "上肢与核心")
        #expect(recovered.plannedSets == 4)
        #expect(recovered.completedSets == 2)
        #expect(recovered.startedAt == startedAt)
    }

    @Test("没有缓存的上下文：不造会话，宁可训练天少计一次")
    func skipsWithoutContext() {
        #expect(SessionRecovery.recover(context: nil, logs: [log()]) == nil)
    }

    @Test("上下文是别人的会话：不造，分母不属于这批日志")
    func skipsWhenContextIsAnotherSession() {
        let other = context(sessionId: UUID())
        #expect(SessionRecovery.recover(context: other, logs: [log()]) == nil)
    }

    @Test("断点没有执行序列：不造，短版的分母只能从自己的序列数")
    func skipsWhenStepsMissing() {
        let bare = WorkoutCheckpoint(
            sessionId: sessionId,
            dayIndex: 1,
            stepIndex: 0,
            totalSteps: 0,
            startedAt: startedAt,
            updatedAt: startedAt,
            steps: nil
        )
        let ctx = WatchContext(checkpoint: bare, dayTitle: "上肢与核心", exercises: exercises)
        #expect(SessionRecovery.recover(context: ctx, logs: [log()]) == nil)
    }

    @Test("没有日志：不造，空会话没有意义")
    func skipsWhenNoLogs() {
        #expect(SessionRecovery.recover(context: context(), logs: []) == nil)
    }

    @Test("日志跨两个会话：不造，不能把两个会话的组混成一个分母")
    func skipsWhenLogsSpanSessions() {
        let mixed = [log(), log(sessionId: UUID())]
        #expect(SessionRecovery.recover(context: context(), logs: mixed) == nil)
    }

    @Test("额外组不抬高完成率，也不抬高分母（ADR-0006）")
    func extraSetsDoNotInflateCompletion() throws {
        let logs = [
            log(setIndex: 1),
            log(setIndex: 2),
            log(setIndex: 3, origin: .extra),
            log(setIndex: 4, origin: .extra),
        ]
        let recovered = try #require(SessionRecovery.recover(context: context(), logs: logs))
        #expect(recovered.plannedSets == 4)
        #expect(recovered.completedSets == 2)
        #expect(recovered.finishedAt == nil)
    }

    @Test("执行序列里带着额外组时，分母仍是计划内的组数")
    func extraSetInStepsDoesNotRaiseDenominator() throws {
        // addExtraSet 会在 setIndex 超出计划组数处插一条；分母不能跟着涨。
        let withExtra = steps + [
            .set(prescriptionId: "p2", setIndex: 3, target: SetTarget(type: .reps, value: 10, perSide: false), restAfterSec: 60),
        ]
        let logs = [1, 2].flatMap { index in
            [log(prescriptionId: "p1", setIndex: index),
             log(prescriptionId: "p2", setIndex: index, minutesAfter: Double(index + 10))]
        } + [log(prescriptionId: "p2", setIndex: 3, origin: .extra, minutesAfter: 30)]
        let recovered = try #require(
            SessionRecovery.recover(context: context(steps: withExtra), logs: logs)
        )
        #expect(recovered.plannedSets == 4)
        #expect(recovered.completedSets == 4)
        #expect(recovered.finishedAt != nil)
    }

    @Test("跳过的组不算完成，降阶的组算")
    func skippedNotCountedDowngradedCounted() throws {
        let logs = [
            log(setIndex: 1, status: .done),
            log(setIndex: 2, status: .skipped),
            log(prescriptionId: "p2", setIndex: 1, status: .downgraded),
        ]
        let recovered = try #require(SessionRecovery.recover(context: context(), logs: logs))
        #expect(recovered.completedSets == 2)
    }

    @Test("日志一条条到达时，每一次都按「已到全部」重算，不是停在第一组")
    func reflectsEveryArrival() throws {
        let all = [
            log(setIndex: 1, minutesAfter: 5),
            log(setIndex: 2, minutesAfter: 10),
            log(prescriptionId: "p2", setIndex: 1, minutesAfter: 20),
            log(prescriptionId: "p2", setIndex: 2, minutesAfter: 25),
        ]
        for arrived in 1...all.count {
            let recovered = try #require(
                SessionRecovery.recover(context: context(), logs: Array(all.prefix(arrived)))
            )
            #expect(recovered.completedSets == arrived)
        }
    }

    @Test("规定组全记完才算结束，结束时间是最后一组计划内组的完成时间")
    func finishedAtIgnoresExtraSets() throws {
        let logs = [
            log(prescriptionId: "p1", setIndex: 1, minutesAfter: 5),
            log(prescriptionId: "p1", setIndex: 2, minutesAfter: 10),
            log(prescriptionId: "p2", setIndex: 1, minutesAfter: 20),
            log(prescriptionId: "p2", setIndex: 2, minutesAfter: 25),
            log(prescriptionId: "p2", setIndex: 3, origin: .extra, minutesAfter: 40),
        ]
        let recovered = try #require(SessionRecovery.recover(context: context(), logs: logs))
        #expect(recovered.completedSets == 4)
        #expect(recovered.finishedAt == startedAt.addingTimeInterval(25 * 60))
    }
}
