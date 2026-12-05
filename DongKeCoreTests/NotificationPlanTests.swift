import Foundation
import Testing
@testable import DongKeCore

@Suite("休息结束通知")
struct RestNotificationTests {
    private let endsAt = Date(timeIntervalSince1970: 1_700_000_300)

    @Test func identifierUsesRestPrefixAndSession() {
        let sessionId = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        let plan = RestNotificationBuilder.make(
            dayIndex: 2,
            sessionId: sessionId,
            endsAt: endsAt,
            nextTitle: "下一项 · 臀桥"
        )
        #expect(plan.identifier == "dk.rest.11111111-2222-3333-4444-555555555555")
        #expect(plan.identifier.hasPrefix(RestNotificationBuilder.prefix))
    }

    @Test func firesExactlyWhenRestEnds() {
        let plan = RestNotificationBuilder.make(
            dayIndex: 1,
            sessionId: UUID(),
            endsAt: endsAt,
            nextTitle: "组间休息"
        )
        #expect(plan.fireAt == endsAt)
        #expect(plan.title.contains("休息"))
        #expect(plan.body.contains("组间休息"))
    }

    @Test func carriesDayIndexForDeepLink() {
        let plan = RestNotificationBuilder.make(
            dayIndex: 5,
            sessionId: UUID(),
            endsAt: endsAt,
            nextTitle: "组间休息"
        )
        #expect(plan.dayIndex == 5)
    }

    @Test("按时效性投递：PRD 把通知级别定成 P0，休息结束要尽量穿透专注模式")
    func deliversAsTimeSensitive() {
        let plan = RestNotificationBuilder.make(
            dayIndex: 1,
            sessionId: UUID(),
            endsAt: endsAt,
            nextTitle: "下一项 · 臀桥"
        )
        #expect(plan.urgency == .timeSensitive)
    }
}

@Suite("通知级别（PRD P0）")
struct NotificationUrgencyTests {
    private var workoutPlan: WorkoutPlan {
        WorkoutPlan(
            meta: PlanMeta(
                title: "单日",
                goal: .generalFitness,
                level: .beginner,
                daysPerWeek: 1,
                sessionMinutes: 30
            ),
            days: [
                PlanDay(
                    dayIndex: 0,
                    weekday: .monday,
                    isRestDay: false,
                    title: "训练",
                    scheduledTime: TimeOfDay(hour: 20, minute: 0),
                    estimatedMinutes: 30,
                    blocks: []
                )
            ]
        )
    }

    @Test("训练提醒全部按时效性投递")
    func remindersAreTimeSensitive() {
        let specs = ReminderPlanBuilder.build(plan: workoutPlan, settings: ReminderSettings(), now: Date())
        #expect(specs.isEmpty == false)
        #expect(specs.allSatisfy { $0.urgency == .timeSensitive })
    }

    @Test("投递级别的语义：只有 timeSensitive 要求穿透专注模式")
    func requestsTimeSensitiveDelivery() {
        #expect(NotificationUrgency.timeSensitive.requestsTimeSensitiveDelivery)
        #expect(NotificationUrgency.standard.requestsTimeSensitiveDelivery == false)
    }
}

@Suite("通知负载")
struct ReminderPayloadTests {
    @Test func weekdayRoundTripsThroughUserInfo() {
        for weekday in Weekday.allCases {
            let payload: [AnyHashable: Any] = ReminderPayload.userInfo(weekday: weekday)
            #expect(ReminderPayload.weekday(from: payload) == weekday)
        }
    }

    @Test func missingOrUnknownWeekdayIsNil() {
        let empty: [AnyHashable: Any] = [:]
        #expect(ReminderPayload.weekday(from: empty) == nil)
        let unknown: [AnyHashable: Any] = [ReminderPayload.weekdayKey: 99]
        #expect(ReminderPayload.weekday(from: unknown) == nil)
        let wrongType: [AnyHashable: Any] = [ReminderPayload.weekdayKey: "1"]
        #expect(ReminderPayload.weekday(from: wrongType) == nil)
    }

    @Test func dayIndexRoundTripsThroughUserInfo() {
        for index in 1...7 {
            let payload: [AnyHashable: Any] = ReminderPayload.userInfo(dayIndex: index)
            #expect(ReminderPayload.dayIndex(from: payload) == index)
        }
        let wrongType: [AnyHashable: Any] = [ReminderPayload.dayIndexKey: "3"]
        #expect(ReminderPayload.dayIndex(from: wrongType) == nil)
    }

    @Test("每日提醒三个键一起带，Watch 侧都能解出来")
    func reminderPayloadCarriesAllThreeKeys() {
        let payload: [AnyHashable: Any] = ReminderPayload.userInfo(
            weekday: .wednesday, dayIndex: 2, planRevision: 7
        )
        #expect(ReminderPayload.weekday(from: payload) == .wednesday)
        #expect(ReminderPayload.dayIndex(from: payload) == 2)
        #expect(ReminderPayload.planRevision(from: payload) == 7)
    }

    @Test("跨进程后 Int 会装箱成 NSNumber，仍要解得出来")
    func payloadSurvivesNumberBoxing() {
        // userInfo 走 UNNotificationRequest 落到另一侧时，Int 变成 NSNumber。
        // 只判 `as? Int` 的写法在真机上会静默解不出来，这里是那条路径的替身。
        let payload: [AnyHashable: Any] = [
            ReminderPayload.dayIndexKey: NSNumber(value: 3),
            ReminderPayload.planRevisionKey: NSNumber(value: 9),
        ]
        #expect(ReminderPayload.dayIndex(from: payload) == 3)
        #expect(ReminderPayload.planRevision(from: payload) == 9)
    }

    @Test("升级前排的旧通知没有 revision，不能当成 0")
    func missingRevisionIsNil() {
        let legacy: [AnyHashable: Any] = [ReminderPayload.dayIndexKey: 1]
        #expect(ReminderPayload.planRevision(from: legacy) == nil)
        #expect(ReminderPayload.planRevision(from: [:] as [AnyHashable: Any]) == nil)
    }
}
