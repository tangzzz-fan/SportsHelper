import Foundation
import Testing
@testable import DongKeCore

/// 手表这一帧该显示什么，是纯函数决定，不靠视图里散落的 if。
/// 这些用例锁的是「当前活动」语义：没有进行中的活动就必须回到待机，
/// 而不是把上一份快照的终态一直挂着。
@Suite("手表当前活动")
struct WatchActivityTests {
    private let sessionId = UUID(uuidString: "00000000-0000-4000-8000-00000000AC01")!

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current
        return calendar
    }

    private var morning: Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 6, hour: 10)) ?? .distantPast
    }

    private func context(
        stepIndex: Int = 0,
        totalSteps: Int = 5,
        revision: Int = 1,
        status: WorkoutCheckpoint.WorkoutStatus = .inProgress,
        updatedAt: Date? = nil
    ) -> WatchContext {
        WatchContext(
            checkpoint: WorkoutCheckpoint(
                sessionId: sessionId,
                dayIndex: 1,
                stepIndex: stepIndex,
                totalSteps: totalSteps,
                startedAt: updatedAt ?? morning,
                updatedAt: updatedAt ?? morning,
                steps: [
                    .set(
                        prescriptionId: "p1",
                        setIndex: 1,
                        target: SetTarget(type: .reps, value: 12, perSide: false),
                        restAfterSec: 60
                    )
                ],
                revision: revision,
                status: status
            ),
            dayTitle: "上肢与核心",
            exercises: [:]
        )
    }

    private func mirror(
        setIndex: Int = 1,
        setCount: Int = 3,
        phase: MicroDoseMirror.Phase = .working,
        totalSeconds: Int = 40,
        endsIn seconds: TimeInterval
    ) -> MicroDoseMirror {
        MicroDoseMirror(
            catalogId: "childs-pose",
            name: "婴儿式",
            setIndex: setIndex,
            setCount: setCount,
            phase: phase,
            endAt: morning.addingTimeInterval(seconds),
            totalSeconds: totalSeconds,
            updatedAt: morning
        )
    }

    @Test("从没收到过活动：待机")
    func nothing() {
        #expect(WatchActivityResolver.display(nil, now: morning, calendar: calendar) == .idle)
    }

    @Test("手机明确发了 idle：待机")
    func explicitIdle() {
        #expect(WatchActivityResolver.display(.idle, now: morning, calendar: calendar) == .idle)
    }

    @Test("今天进行中的训练：显示训练页")
    func liveWorkout() {
        let activity = WatchActivity.workout(context())
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .workout(context()))
    }

    @Test("训练已结束：回落待机，不再常驻「训练已结束」")
    func completedWorkout() {
        let activity = WatchActivity.workout(context(status: .completed))
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .idle)
    }

    @Test("放弃的训练：回落待机")
    func abandonedWorkout() {
        let activity = WatchActivity.workout(context(status: .abandoned))
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .idle)
    }

    @Test("跨天的训练：回落待机，不再常驻「本次训练已过期」")
    func staleWorkout() {
        let yesterday = morning.addingTimeInterval(-24 * 60 * 60)
        let activity = WatchActivity.workout(context(stepIndex: 1, updatedAt: yesterday))
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .idle)
    }

    @Test("已经走完全部步骤：回落待机")
    func exhaustedWorkout() {
        let activity = WatchActivity.workout(context(stepIndex: 5, totalSteps: 5))
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .idle)
    }

    @Test("计划改版但当天进行中：仍按训练显示，让「计划已更新」那页能出来")
    func planChangedWorkout() {
        let activity = WatchActivity.workout(context(revision: 1))
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .workout(context(revision: 1)))
    }

    @Test("微剂量进行中：显示镜像")
    func liveMicroDose() {
        let dose = mirror(endsIn: 25)
        #expect(
            WatchActivityResolver.display(.microDose(dose), now: morning, calendar: calendar)
                == .microDose(dose)
        )
    }

    @Test("刚过结束时刻但在宽限内：仍显示，避免相位切换时闪一下待机")
    func microDoseWithinGrace() {
        let dose = mirror(endsIn: -30)
        #expect(
            WatchActivityResolver.display(.microDose(dose), now: morning, calendar: calendar)
                == .microDose(dose)
        )
    }

    @Test("超过宽限：手机不在了，回落待机，别停在 00:00")
    func microDoseExpired() {
        let dose = mirror(endsIn: -(WatchActivityResolver.microDoseGrace + 30))
        #expect(WatchActivityResolver.display(.microDose(dose), now: morning, calendar: calendar) == .idle)
    }

    @Test("畸形的微剂量载荷（组数 0）：不显示")
    func malformedSetCount() {
        let dose = mirror(setIndex: 1, setCount: 0, endsIn: 20)
        #expect(WatchActivityResolver.display(.microDose(dose), now: morning, calendar: calendar) == .idle)
    }

    @Test("畸形的微剂量载荷（时长为 0）：不显示，否则环会除零")
    func malformedTotal() {
        let dose = mirror(totalSeconds: 0, endsIn: 20)
        #expect(WatchActivityResolver.display(.microDose(dose), now: morning, calendar: calendar) == .idle)
    }

    @Test("组号越界：不显示")
    func outOfRangeSetIndex() {
        let dose = mirror(setIndex: 4, setCount: 3, endsIn: 20)
        #expect(WatchActivityResolver.display(.microDose(dose), now: morning, calendar: calendar) == .idle)
    }

    @Test("三种载荷都能编码往返")
    func codableRoundTrip() throws {
        let encoder = JSONEncoder()
        let decoder = JSONDecoder()
        let activities: [WatchActivity] = [
            .idle,
            .workout(context()),
            .microDose(mirror(endsIn: 30)),
        ]
        for activity in activities {
            let data = try encoder.encode(activity)
            #expect(try decoder.decode(WatchActivity.self, from: data) == activity)
        }
    }

    @Test("老版本只发 context：解码成训练活动")
    func legacyContextPayload() throws {
        let data = try JSONEncoder().encode(context())
        let activity = WatchActivity.legacyContext(data)
        #expect(activity?.kind == .workout)
        #expect(
            WatchActivityResolver.display(activity, now: morning, calendar: calendar)
                == .workout(context())
        )
    }

    @Test("判别位说 workout 却没有上下文：不显示，别崩")
    func workoutWithoutPayload() {
        let activity = WatchActivity(kind: .workout)
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .idle)
    }

    @Test("判别位说 microDose 却没有镜像：不显示")
    func microDoseWithoutPayload() {
        let activity = WatchActivity(kind: .microDose)
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .idle)
    }

    @Test("判别位说 idle 却捎带训练：仍按待机，判别位说了算")
    func idleWithPaylooad() {
        let activity = WatchActivity(kind: .idle, workout: context())
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .idle)
    }

    @Test("微剂量结束后还有进行中的训练：回到训练页")
    func backToLiveWorkout() {
        let activity = WatchActivityResolver.afterLocalActivity(
            cached: context(stepIndex: 2),
            now: morning,
            calendar: calendar
        )
        #expect(activity == .workout(context(stepIndex: 2)))
    }

    @Test("微剂量结束后训练已结束：待机，别把结束的会话又摆出来")
    func backToFinishedWorkout() {
        let activity = WatchActivityResolver.afterLocalActivity(
            cached: context(status: .completed),
            now: morning,
            calendar: calendar
        )
        #expect(activity == .idle)
    }

    @Test("微剂量结束后缓存是昨天的：待机")
    func backToStaleWorkout() {
        let yesterday = morning.addingTimeInterval(-24 * 60 * 60)
        let activity = WatchActivityResolver.afterLocalActivity(
            cached: context(stepIndex: 1, updatedAt: yesterday),
            now: morning,
            calendar: calendar
        )
        #expect(activity == .idle)
    }

    @Test("微剂量结束后没有缓存：待机")
    func backToNothing() {
        #expect(
            WatchActivityResolver.afterLocalActivity(cached: nil, now: morning, calendar: calendar)
                == .idle
        )
    }

    @Test("腕上跟练额度用完：停在升级引导页，不是待机也不是训练页")
    func proRequiredPageShows() {
        let activity = WatchActivity.proRequired(at: morning)
        #expect(WatchActivityResolver.display(activity, now: morning, calendar: calendar) == .proRequired)
        #expect(
            WatchActivityResolver.display(
                activity,
                now: morning.addingTimeInterval(WatchActivityResolver.proRequiredGrace - 1),
                calendar: calendar
            ) == .proRequired
        )
    }

    @Test("升级引导页会过期：手机再没消息就回待机，别把一句话挂一整天")
    func proRequiredPageExpires() {
        let activity = WatchActivity.proRequired(at: morning)
        #expect(
            WatchActivityResolver.display(
                activity,
                now: morning.addingTimeInterval(WatchActivityResolver.proRequiredGrace + 1),
                calendar: calendar
            ) == .idle
        )
    }

    @Test("老版本载荷没有升级引导字段也照样解出来")
    func decodesLegacyPayload() throws {
        let data = try #require(#"{"kind":"idle"}"#.data(using: .utf8))
        let decoded = try JSONDecoder().decode(WatchActivity.self, from: data)
        #expect(decoded.kind == .idle)
        #expect(decoded.proRequiredAt == nil)
    }
}
