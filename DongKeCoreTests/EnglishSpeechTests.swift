import Foundation
import Testing
@testable import DongKeCore

/// ADR-0007 要求「一拍一句、封闭词表」。英文不许录离线音条，所以口令必须短到
/// 系统 TTS 一口气念完听得清——这里用「≤ 8 词、无汉字、语气与中文一致」来钉。
@Suite("英文播报与结束语")
struct EnglishSpeechTests {
    private func containsHan(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
    }

    private func wordCount(_ text: String) -> Int {
        text.split(whereSeparator: { $0 == " " || $0 == "," }).count
    }

    private let day0 = Date(timeIntervalSince1970: 1_700_000_000)

    private func log(
        _ value: Int,
        load: Load? = nil,
        status: SetStatus = .done,
        setIndex: Int = 1,
        daysLater: Double = 0
    ) -> SetLog {
        SetLog(
            sessionId: UUID(),
            prescriptionId: "p1",
            catalogId: "squat",
            targetType: .reps,
            setIndex: setIndex,
            status: status,
            plannedValue: value,
            actualValue: value,
            actualLoad: load,
            completedAt: day0.addingTimeInterval(daysLater * 86_400)
        )
    }

    private func recap(_ logs: [SetLog], planned: Int) -> SessionRecap {
        SessionRecap(logs: logs, plannedSets: planned, startedAt: day0, finishedAt: day0.addingTimeInterval(600))
    }

    @Test("组开始：动作名 + 第几组 + 剂量，就是 ADR 里写的那句")
    func setStartEnglish() {
        let announcement = WorkoutAnnouncement.setStart(
            name: "Squat",
            setIndex: 1,
            totalSets: 4,
            dose: "12 reps"
        )
        #expect(announcement.text(in: .en) == "Squat, set 1 of 4, 12 reps")
    }

    @Test("休息、倒数、结束与总览都有英文，且不超过 8 词")
    func restAndSummaryEnglish() {
        let cases: [WorkoutAnnouncement] = [
            .restStart(seconds: 60),
            .restStart(seconds: 90),
            .restCountdown(secondsLeft: 3),
            .restFinished,
            .blockBreak(seconds: 90, nextLabel: "Squat, 12 reps"),
            .sessionStart(exerciseCount: 4, totalSets: 12),
            .finished(completedSets: 6, plannedSets: 8),
            .finishedWithExtras(completedSets: 8, plannedSets: 8, extraSets: 2)
        ]
        for announcement in cases {
            let text = announcement.text(in: .en)
            #expect(text.isEmpty == false)
            #expect(containsHan(text) == false, "英文口令含汉字：\(text)")
            #expect(wordCount(text) <= 8, "\(text) 超过 8 词")
        }
        #expect(WorkoutAnnouncement.restStart(seconds: 60).text(in: .en) == "Rest 60 seconds")
        #expect(WorkoutAnnouncement.restStart(seconds: 90).text(in: .en) == "Rest 90 seconds")
        #expect(WorkoutAnnouncement.restFinished.text(in: .en) == "Rest over")
        #expect(WorkoutAnnouncement.restCountdown(secondsLeft: 3).text(in: .en) == "3")
    }

    @Test("中文口令一个字都不变（零回归）")
    func chineseUnaffected() {
        let announcement = WorkoutAnnouncement.setStart(name: "深蹲", setIndex: 1, totalSets: 4, dose: "12 次")
        #expect(announcement.text(in: .zhHans) == announcement.text)
        #expect(announcement.text.contains("深蹲"))
        #expect(WorkoutAnnouncement.durationText(90) == "1 分 30 秒")
    }

    @Test("时长文案：英文用 sec / min")
    func durationText() {
        #expect(WorkoutAnnouncement.durationText(45, in: .en) == "45 seconds")
        #expect(WorkoutAnnouncement.durationText(60, in: .en) == "60 seconds")
        #expect(WorkoutAnnouncement.durationText(90, in: .en) == "90 seconds")
        #expect(WorkoutAnnouncement.durationText(120, in: .en) == "2 minutes")
        #expect(WorkoutAnnouncement.durationText(150, in: .en) == "2 minutes 30 seconds")
    }

    @Test("构建器按语言取英文剂量与英文要领")
    func builderSpeaksEnglish() throws {
        // 英文用户的计划本身是英文名（导入或 AI 生成时按语言写入），这里照着造一份。
        var plan = PlanGenerator.makePlan(profile: UserProfile())
        plan.days = plan.days.enumerated().map { index, day in
            var copy = day
            copy.dayIndex = index
            copy.blocks = day.blocks.map { block in
                var fixed = block
                fixed.items = block.items.map { item in
                    var localized = item
                    localized.name = ExerciseLibrary.entry(for: item.catalogId)?.name(in: .en) ?? item.name
                    return localized
                }
                return fixed
            }
            return copy
        }
        let dayIndex = try #require(plan.days.firstIndex { !$0.isRestDay })
        let builder = WorkoutAnnouncementBuilder(plan: plan, dayIndex: dayIndex, language: .en)
        let first = try #require(
            (0..<60).lazy.compactMap { builder.announcement(forStepAt: $0) }.first
        )
        #expect(containsHan(first.text(in: .en)) == false)
        #expect(first.text(in: .en).contains("set 1 of"))

        let prompts = builder.prompts(at: 0)
        for timed in prompts {
            if case let .focus(cue) = timed.prompt {
                #expect(containsHan(cue) == false)
            }
        }
    }

    @Test("中文快照的老计划在英文界面也念英文名")
    func chinesePlanSpeaksEnglishNames() throws {
        // 老数据与示例计划的动作名是落库时的中文快照，播报不能照着念。
        let plan = PlanGenerator.makePlan(profile: UserProfile())
        let dayIndex = try #require(plan.days.first(where: { !$0.isRestDay })?.dayIndex)
        let builder = WorkoutAnnouncementBuilder(plan: plan, dayIndex: dayIndex, language: .en)
        let first = try #require(
            (0..<60).lazy.compactMap { builder.announcement(forStepAt: $0) }.first
        )
        #expect(containsHan(first.text(in: .en)) == false, "英文台词里还有中文：\(first.text(in: .en))")
    }

    @Test("结束语：英文说破纪录与降阶，中文原句不变")
    func narrativeEnglish() {
        let load = Load(type: .dumbbell, value: 10)
        let englishLine = SessionNarrative.headline(
            logs: [log(12, load: load)],
            history: [log(10, load: load, daysLater: -7)],
            recap: recap([log(12, load: load)], planned: 1),
            language: .en
        )
        #expect(englishLine == "Squat 10kg for 12 reps, up 2 reps from last time")
        #expect(containsHan(englishLine ?? "") == false)

        let chineseLine = SessionNarrative.headline(
            logs: [log(12, load: load)],
            history: [log(10, load: load, daysLater: -7)],
            recap: recap([log(12, load: load)], planned: 1)
        )
        #expect(chineseLine == "深蹲 10kg 做了 12 个，比上次多 2 个")
    }
}
