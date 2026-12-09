import Foundation
import Testing
@testable import DongKeCore

@Suite("英文回执、提示词与一句话解析")
struct EnglishCopyTests {
    private func containsHan(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
    }

    private func englishPlan() -> WorkoutPlan {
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
        return plan
    }

    private func squatLogs() -> [SetLog] {
        let start = Date(timeIntervalSinceNow: -3_600)
        return (1...3).map { index in
            SetLog(
                sessionId: UUID(),
                prescriptionId: "p1",
                catalogId: "squat",
                targetType: .reps,
                setIndex: index,
                status: index == 3 ? .downgraded : .done,
                plannedValue: 12,
                actualValue: index == 3 ? 8 : 12,
                completedAt: start.addingTimeInterval(Double(index) * 120)
            )
        }
    }

    @Test("英文回执：表头、列名、修订提示全英文，没有汉字")
    func receiptInEnglish() {
        let receipt = TrainingReceiptBuilder.build(
            logs: squatLogs(),
            plan: englishPlan(),
            weeks: 4,
            language: .en
        )
        #expect(receipt.body.contains("DongKe training receipt · last 4 weeks"))
        #expect(receipt.body.contains("Effective sets:"))
        #expect(receipt.body.contains("Exercise | Planned | Last session actual | Downgraded | Skipped | Best"))
        #expect(receipt.body.contains("Squat"))
        #expect(containsHan(receipt.body) == false)
        #expect(receipt.text.contains("Revise the plan based on this"))
        #expect(containsHan(receipt.text.replacingOccurrences(of: PlanSchemaJSON.text, with: "")) == false)
    }

    @Test("中文回执一个字不变（零回归）")
    func receiptStaysChinese() {
        let receipt = TrainingReceiptBuilder.build(logs: squatLogs(), plan: PlanGenerator.makePlan(profile: UserProfile()))
        #expect(receipt.body.hasPrefix("动刻训练回执 · 最近 4 周"))
        #expect(receipt.body.contains("有效组"))
        #expect(receipt.text.contains("请据此修订计划"))
        #expect(receipt.language == .zhHans)
    }

    @Test("英文提示词：system 与 user 都没有汉字，且点名了 catalogId")
    func promptInEnglish() {
        let profile = UserProfile()
        let system = AIPromptBuilder.systemPrompt(language: .en)
        #expect(system.contains("workout plan generator"))
        #expect(system.contains("squat(Squat/"))
        #expect(containsHan(system.replacingOccurrences(of: PlanSchemaJSON.text, with: "")) == false)

        let brief = PlanBriefParser.parse("I want to lose fat, 3x/week, 30 min, dumbbells only")
        let user = AIPromptBuilder.userBrief(profile: profile, brief: brief, language: .en)
        #expect(user.contains("Goal: fat loss"))
        #expect(user.contains("3 days a week"))
        #expect(user.contains("about 30 minutes per session"))
        #expect(user.contains("Dumbbell"))
        #expect(containsHan(user) == false)
    }

    @Test("中文提示词保持原样（零回归）")
    func promptStaysChinese() {
        let system = AIPromptBuilder.systemPrompt()
        #expect(system.contains("你是健身计划生成器"))
        let user = AIPromptBuilder.userBrief(profile: UserProfile(), extraNote: "")
        #expect(user.contains("身高"))
        #expect(user.contains("请按以上条件生成一周计划"))
    }

    @Test("英文一句话：目标、频次、时长、器械、伤病都能认出来")
    func englishBriefParsing() {
        let brief = PlanBriefParser.parse("I want to lose fat, 3x/week, 30 min, dumbbells only, knees hurt")
        #expect(brief.goal == .loseFat)
        #expect(brief.daysPerWeek == 3)
        #expect(brief.sessionMinutes == 30)
        #expect(brief.equipment == [.dumbbell])
        #expect(brief.avoid.isEmpty == false)
        #expect(brief.isVague == false)
    }

    @Test("英文一句话：每周天数、每次时长与目标各自的写法")
    func englishBriefVariants() {
        #expect(PlanBriefParser.parse("train 4 times per week").daysPerWeek == 4)
        #expect(PlanBriefParser.parse("every day, 45 minutes").daysPerWeek == 7)
        #expect(PlanBriefParser.parse("every day, 45 minutes").sessionMinutes == 45)
        #expect(PlanBriefParser.parse("build muscle with a resistance band").goal == .buildMuscle)
        #expect(PlanBriefParser.parse("bodyweight only, improve mobility").equipment == [.bodyweight])
        #expect(PlanBriefParser.parse("bodyweight only, improve mobility").goal == .mobility)
    }

    @Test("中文一句话不受英文规则影响（零回归）")
    func chineseBriefUnaffected() {
        let brief = PlanBriefParser.parse("想减脂，每周三次，每次 30 分钟，只有哑铃")
        #expect(brief.goal == .loseFat)
        #expect(brief.daysPerWeek == 3)
        #expect(brief.equipment == [.dumbbell])
    }
}
