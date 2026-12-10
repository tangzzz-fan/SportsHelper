import Foundation

public enum WeeklyScheduleGenerator {
    private static let minutesPerDay = 24 * 60

    public static func makeSpecs(
        plan: WorkoutPlan,
        settings: ReminderSettings,
        now: Date,
        language: CoreLanguage = .zhHans
    ) -> [ReminderSpec] {
        guard settings.enabled else { return [] }

        return plan.days.filter { !$0.isRestDay }.compactMap { day in
            let workoutTime = day.scheduledTime ?? settings.defaultTime
            // 提醒跟着实际开练走：只挪提醒，不动计划里的训练时刻。
            let shift = settings.shift(for: day.weekday)
            let rawMinutes = workoutTime.minutesSinceMidnight - settings.leadMinutes + shift
            let weekday: Weekday
            let triggerMinutes: Int

            if rawMinutes < 0 {
                triggerMinutes = rawMinutes + minutesPerDay
                weekday = day.weekday.previous
            } else {
                triggerMinutes = rawMinutes % minutesPerDay
                weekday = day.weekday
            }

            guard let triggerTime = TimeOfDay(minutesSinceMidnight: triggerMinutes) else { return nil }

            return ReminderSpec(
                id: "dk.plan.\(plan.id.uuidString).\(weekday.rawValue)",
                weekday: weekday,
                dayIndex: day.dayIndex,
                planRevision: plan.revision,
                triggerTime: triggerTime,
                workoutTime: workoutTime,
                title: language.pick(zh: "该练了 · \(day.title)", en: "Time to train · \(day.title)"),
                body: language.pick(
                    zh: "今天 \(exerciseCount(in: day)) 个动作，约 \(day.estimatedMinutes) 分钟",
                    en: "\(exerciseCount(in: day)) exercises today, about \(day.estimatedMinutes) min"
                ),
                kind: .workout
            )
        }
    }

    private static func exerciseCount(in day: PlanDay) -> Int {
        day.blocks.reduce(0) { total, block in
            total + block.items.count * max(1, block.rounds)
        }
    }
}
