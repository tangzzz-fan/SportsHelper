import Foundation
import Testing
@testable import DongKeCore

@Suite("Core 双语层")
struct LocalizationCoreTests {
    private func containsHan(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
    }

    @Test("语言判定：英文系统走 en，其余回落中文")
    func languageResolution() {
        #expect(CoreLanguage(locale: Locale(identifier: "en_US")) == .en)
        #expect(CoreLanguage(locale: Locale(identifier: "en-GB")) == .en)
        #expect(CoreLanguage(locale: Locale(identifier: "zh-Hans-CN")) == .zhHans)
        #expect(CoreLanguage(locale: Locale(identifier: "ja_JP")) == .zhHans)
        #expect(CoreLanguage.fallback == .zhHans)
    }

    @Test("58 个内置动作英文覆盖 100%，且没有空串与汉字残留")
    func catalogCoverage() throws {
        #expect(ExerciseLibrary.all.count == 58)
        #expect(ExerciseCatalogEN.table.count == 58)

        for entry in ExerciseLibrary.all {
            let text = try #require(ExerciseCatalogEN.text(for: entry.id), "缺英文条目：\(entry.id)")
            #expect(text.name.isEmpty == false, "\(entry.id) 英文名为空")
            #expect(containsHan(text.name) == false, "\(entry.id) 英文名含汉字：\(text.name)")
            #expect(text.cues.count >= 2, "\(entry.id) 要点少于 2 条")
            #expect(text.mistakes.count >= 2, "\(entry.id) 常见错误少于 2 条")
            #expect(text.regressionName.isEmpty == false, "\(entry.id) 退阶名为空")

            for line in text.cues + text.mistakes {
                #expect(line.trimmingCharacters(in: .whitespaces).isEmpty == false, "\(entry.id) 有空白文案")
                #expect(containsHan(line) == false, "\(entry.id) 英文文案含汉字：\(line)")
            }
        }
    }

    @Test("英文名不重复：复制粘贴漏改会在这里露馅")
    func catalogNamesAreUnique() {
        let names = ExerciseCatalogEN.table.values.map(\.name)
        #expect(Set(names).count == names.count)
    }

    @Test("动作按语言取名与取要点，中文侧保持原样")
    func entryTextByLanguage() throws {
        let squat = try #require(ExerciseLibrary.entry(for: "squat"))
        #expect(squat.name(in: .zhHans) == "深蹲")
        #expect(squat.name(in: .en) == "Squat")
        #expect(squat.cues(in: .zhHans) == squat.cues)
        #expect(squat.cues(in: .en).isEmpty == false)
        #expect(squat.cues(in: .en).allSatisfy { containsHan($0) == false })
        #expect(squat.regressionName(in: .en) == "Wall sit")
        #expect(squat.tagText(in: .en) == "Bodyweight")
        #expect(squat.tagText(in: .zhHans) == "徒手")
    }

    @Test("剂量文案：英文用 reps / sec / km，中文保持原口径")
    func doseTextByLanguage() {
        #expect(SetTarget(type: .reps, value: 12, perSide: false).doseText(in: .en) == "12 reps")
        #expect(SetTarget(type: .reps, value: 1, perSide: true).doseText(in: .en) == "1 rep")
        #expect(SetTarget(type: .durationSec, value: 45, perSide: false).doseText(in: .en) == "45 sec")
        #expect(SetTarget(type: .distanceM, value: 40, perSide: false).doseText(in: .en) == "40 m")
        #expect(SetTarget(type: .distanceM, value: 1200, perSide: false).doseText(in: .en) == "1.2 km")

        #expect(SetTarget(type: .reps, value: 12, perSide: false).doseText == "12 次")
        #expect(SetTarget(type: .durationSec, value: 45, perSide: false).doseText(in: .zhHans) == "45 秒")
        #expect(SetTarget(type: .distanceM, value: 1200, perSide: false).doseText(in: .zhHans) == "1.2 公里")
    }

    @Test("星期：英文全名与三字母缩写，中文侧两者都是「周X」")
    func weekdayNames() {
        #expect(Weekday.thursday.name(in: .en) == "Thursday")
        #expect(Weekday.thursday.shortName(in: .en) == "Thu")
        #expect(Weekday.thursday.shortName(in: .zhHans) == "周四")
        #expect(Weekday.thursday.name(in: .zhHans) == "周四")

        let shorts = Weekday.allCases.map { $0.shortName(in: .en) }
        #expect(shorts.allSatisfy { $0.count == 3 })
        #expect(shorts.allSatisfy { containsHan($0) == false })
        #expect(Set(shorts).count == shorts.count)
    }

    @Test("计划投影：英文界面下中文快照的动作名换成英文，中文界面原样")
    func planNameProjection() throws {
        var plan = PlanGenerator.makePlan(profile: UserProfile())
        let dayIndex = try #require(plan.days.first(where: { !$0.isRestDay })?.dayIndex)
        let original = try #require(
            plan.days.first(where: { $0.dayIndex == dayIndex })?.blocks.first?.items.first
        )
        #expect(containsHan(original.name))

        let english = PlanLocalization.localized(plan, language: .en)
        let localized = try #require(
            english.days.first(where: { $0.dayIndex == dayIndex })?.blocks.first?.items.first
        )
        let entry = try #require(ExerciseLibrary.entry(for: original.catalogId))
        #expect(localized.name == entry.name(in: .en))
        #expect(containsHan(localized.name) == false)

        let chinese = PlanLocalization.localized(plan, language: .zhHans)
        #expect(chinese == plan, "中文界面不该改动计划里的任何字")

        // 自定义动作不在内置库里，名字必须原样保留。
        let custom = ExercisePrescription(
            itemId: "u1",
            catalogId: "user_farmer_carry",
            name: "农夫行走",
            sets: 3,
            target: SetTarget(type: .durationSec, value: 40, perSide: false),
            restSec: 60
        )
        #expect(PlanLocalization.name(for: custom, language: .en) == "农夫行走")
    }

    @Test("Core 的展示文案英文侧不残留汉字（这批都是直接进 Text 的）")
    func coreDisplayCopyHasNoHanInEnglish() throws {
        for health in [ReminderHealth.disabled, .denied, .notDetermined, .incomplete(missing: 2)] {
            #expect(containsHan(health.message(in: .en)) == false)
            #expect(containsHan(health.actionTitle(in: .en)) == false)
            #expect(health.message(in: .zhHans) == health.message)
            #expect(health.actionTitle(in: .zhHans) == health.actionTitle)
        }

        for failure in VoiceInputFailure.allCases {
            #expect(containsHan(failure.message(in: .en)) == false)
            #expect(failure.message(in: .zhHans) == failure.message)
        }

        let copyKeys: [VoiceInputCopy.Key] = [
            .actionStart, .actionStop, .actionCancel, .openSettings, .capHint, .privacy,
            .listeningHint, .onlineTitle, .onlineBody, .onlineAccept, .onlineDecline,
            .permissionTitle, .permissionBody, .settingsHint
        ]
        for key in copyKeys {
            #expect(containsHan(VoiceInputCopy.localized(key, .en)) == false)
        }
        #expect(VoiceInputCopy.localized(.privacy, .zhHans) == VoiceInputCopy.privacy)

        let highlights = WeekHighlights(actions: ["深蹲", "硬拉"])
        #expect(containsHan(try #require(highlights.headline(in: .en))) == false)
        #expect(try #require(highlights.names(in: .en)) == "深蹲, 硬拉")
        #expect(highlights.names(in: .zhHans) == "深蹲、硬拉")

        for rack in [LoadRack.step25, LoadRack.fixedDumbbells] {
            #expect(containsHan(rack.title(in: .en)) == false)
            #expect(containsHan(rack.detail(in: .en)) == false)
            #expect(rack.title(in: .zhHans) == rack.title)
        }

        let squat = try #require(ExerciseLibrary.entry(for: "squat"))
        #expect(containsHan(squat.primaryMuscleText(in: .en)) == false)
        #expect(squat.primaryMuscleText(in: .zhHans) == squat.primaryMuscleText)
        #expect(containsHan(squat.tagText(in: .en)) == false)
    }

    @Test("枚举文案：英文侧无汉字")
    func enumNamesHaveNoResidue() {
        for group in ExerciseGroup.allCases {
            #expect(containsHan(group.title(in: .en)) == false)
        }
        for equipment in Equipment.allCases {
            #expect(containsHan(equipment.name(in: .en)) == false)
        }
        for part in BodyPart.allCases {
            #expect(containsHan(part.name(in: .en)) == false)
        }
        for muscle in Muscle.allCases {
            #expect(containsHan(muscle.name(in: .en)) == false)
        }
    }
}

@Suite("英文粘贴解析")
struct EnglishImportTests {
    private func containsHan(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
    }

    private func items(_ text: String) -> [ExercisePrescription] {
        PlanImportService.parse(text, language: .en)
            .plan?.days.filter { !$0.isRestDay }.flatMap { $0.blocks.flatMap(\.items) } ?? []
    }

    @Test("ChatGPT 常见的五种英文格式都能解析，动作名保持英文")
    func parsesCommonEnglishFormats() {
        let samples = [
            """
            Day 1: Upper Body
            - Push-ups: 3 sets of 12 reps (60s rest)
            - Dumbbell rows: 3 sets of 10 reps per side
            - Shoulder press: 3 sets of 10 reps
            """,
            """
            Day 2 - Lower Body
            Squats 4x12, 90s rest
            Lunges 3x10 each leg
            Glute bridge 3x15
            """,
            """
            | Day | Exercise | Sets | Reps |
            | --- | --- | --- | --- |
            | Mon | Plank | 3 | 45 sec |
            | Mon | Dead bug | 3 | 10 |
            | Wed | Squat | 4 | 12 |
            """,
            """
            Monday: Full Body
            Superset A1: Goblet Squats 3x12
            A2: Dumbbell Rows 3x12
            Superset B1: Push-ups 3x10
            """,
            """
            Wed — Core
            Dead bug 3 sets of 10 per side
            Side plank 3 x 30 seconds
            Russian twist 3x20
            """
        ]

        for text in samples {
            let parsed = items(text)
            #expect(parsed.count >= 3, "解析出的动作太少：\(parsed.map(\.name))")
            for item in parsed {
                #expect(containsHan(item.name) == false, "英文导入出现了中文名：\(item.name)")
            }
        }
    }

    @Test("英文导入的动作名就是英文库里的名字")
    func namesComeFromEnglishCatalog() {
        let parsed = items("Day 1: Lower\nSquats 4x12\nGlute bridge 3x15")
        #expect(parsed.map(\.name) == ["Squat", "Glute bridge"])
    }

    @Test("中文导入仍取中文名（零回归）")
    func chineseImportStillChinese() {
        let parsed = PlanImportService.parse("周一 深蹲 4组×12次，休息90秒").plan?
            .days.filter { !$0.isRestDay }.flatMap { $0.blocks.flatMap(\.items) } ?? []
        #expect(parsed.map(\.name) == ["深蹲"])
    }

    @Test("写在数字前面的休息时长要认：「90s rest」「(60s rest)」")
    func restBeforeNumber() {
        let parsed = items("Day 1\nSquats 4x12, 90s rest\nPush-ups 3x10 (60s rest)")
        #expect(parsed.first?.restSec == 90)
        #expect(parsed.last?.restSec == 60)
    }

    @Test("组数后跟裸数字的次数：「3 sets of 10 per side」")
    func repsAfterSetsOf() throws {
        let item = try #require(items("Dead bug 3 sets of 10 per side").first)
        #expect(item.sets == 3)
        #expect(item.target.value == 10)
        #expect(item.target.type == .reps)
        #expect(item.target.perSide)
    }

    @Test("表格里次数列写时长时按时长算，不当成次数")
    func tableCellWithDuration() throws {
        let parsed = items("""
        | Day | Exercise | Sets | Reps |
        | --- | --- | --- | --- |
        | Mon | Plank | 3 | 45 sec |
        """)
        let plank = try #require(parsed.first)
        #expect(plank.target.type == .durationSec)
        #expect(plank.target.value == 45)
    }
}
