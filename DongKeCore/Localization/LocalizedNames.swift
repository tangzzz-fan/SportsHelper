import Foundation

public extension ExerciseEntry {
    /// 展示名。英文表缺条目时回落中文，宁可露出一种语言也不要空白。
    func name(in language: CoreLanguage) -> String {
        guard language == .en, let text = ExerciseCatalogEN.text(for: id) else { return name }
        return text.name
    }

    func cues(in language: CoreLanguage) -> [String] {
        guard language == .en, let text = ExerciseCatalogEN.text(for: id), text.cues.isEmpty == false else {
            return cues
        }
        return text.cues
    }

    func mistakes(in language: CoreLanguage) -> [String] {
        guard language == .en, let text = ExerciseCatalogEN.text(for: id), text.mistakes.isEmpty == false else {
            return mistakes
        }
        return text.mistakes
    }

    func regressionName(in language: CoreLanguage) -> String {
        guard language == .en, let text = ExerciseCatalogEN.text(for: id) else { return regressionName }
        return text.regressionName
    }

    func tagText(in language: CoreLanguage) -> String {
        let equipmentName = equipment.name(in: language)
        return isStatic
            ? language.pick(zh: "静力 · \(equipmentName)", en: "Static · \(equipmentName)")
            : equipmentName
    }
}

public extension ExerciseGroup {
    func title(in language: CoreLanguage) -> String {
        switch self {
        case .lower: language.pick(zh: "下肢", en: "Lower body")
        case .upper: language.pick(zh: "上肢", en: "Upper body")
        case .core: language.pick(zh: "核心", en: "Core")
        }
    }
}

public extension Equipment {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .bodyweight: language.pick(zh: "徒手", en: "Bodyweight")
        case .dumbbell: language.pick(zh: "哑铃", en: "Dumbbell")
        case .band: language.pick(zh: "弹力带", en: "Resistance band")
        case .kettlebell: language.pick(zh: "壶铃", en: "Kettlebell")
        case .bench: language.pick(zh: "卧凳", en: "Bench")
        }
    }
}

public extension BodyPart {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .shoulderNeck: language.pick(zh: "肩颈", en: "shoulder & neck")
        case .lowerBack: language.pick(zh: "腰", en: "lower back")
        case .knee: language.pick(zh: "膝", en: "knee")
        case .hip: language.pick(zh: "髋", en: "hip")
        case .elbow: language.pick(zh: "肘", en: "elbow")
        case .wrist: language.pick(zh: "腕", en: "wrist")
        case .ankle: language.pick(zh: "踝", en: "ankle")
        }
    }

    /// 英文口令里提到伤病时用的复数列表，例如 "avoid: knees, lower back"。
    static func list(_ parts: Set<BodyPart>, in language: CoreLanguage) -> String {
        parts.map { $0.name(in: language) }.sorted().joined(separator: ", ")
    }
}

public extension Muscle {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .quads: language.pick(zh: "股四头", en: "quads")
        case .hamstrings: language.pick(zh: "腘绳", en: "hamstrings")
        case .glutes: language.pick(zh: "臀", en: "glutes")
        case .calves: language.pick(zh: "小腿", en: "calves")
        case .chest: language.pick(zh: "胸", en: "chest")
        case .back: language.pick(zh: "背", en: "back")
        case .shoulders: language.pick(zh: "肩", en: "shoulders")
        case .arms: language.pick(zh: "臂", en: "arms")
        case .core: language.pick(zh: "核心", en: "core")
        }
    }
}

public extension SetTarget {
    func doseText(in language: CoreLanguage) -> String {
        switch type {
        case .reps:
            return language.pick(zh: "\(value) 次", en: value == 1 ? "1 rep" : "\(value) reps")
        case .durationSec:
            return language.pick(zh: "\(value) 秒", en: "\(value) sec")
        case .distanceM:
            guard value >= 1000 else {
                return language.pick(zh: "\(value) 米", en: "\(value) m")
            }
            let kilometers = Double(value) / 1000
            let amount = kilometers == kilometers.rounded()
                ? String(Int(kilometers))
                : String(format: "%.1f", kilometers)
            return language.pick(zh: "\(amount) 公里", en: "\(amount) km")
        }
    }
}

public extension Weekday {
    func name(in language: CoreLanguage) -> String {
        guard language == .en else { return chineseName }
        return englishName.prefix(1).uppercased() + englishName.dropFirst()
    }

    /// 三字母缩写（`Thu`）：计划行里星期、今天徽章、时间挤在同一行，
    /// 全名 `Thursday` 在 44pt 槽里会把当天标题挤成两行。
    func shortName(in language: CoreLanguage) -> String {
        guard language == .en else { return chineseName }
        return String(englishName.prefix(3)).capitalized
    }
}

public extension Sex {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .female: language.pick(zh: "女", en: "female")
        case .male: language.pick(zh: "男", en: "male")
        case .unspecified: language.pick(zh: "不说", en: "unspecified")
        }
    }
}

public extension PlanGoal {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .loseFat: language.pick(zh: "减脂", en: "fat loss")
        case .buildMuscle: language.pick(zh: "增肌", en: "muscle gain")
        case .endurance: language.pick(zh: "耐力", en: "endurance")
        case .generalFitness: language.pick(zh: "综合体能", en: "general fitness")
        case .mobility: language.pick(zh: "灵活性", en: "mobility")
        }
    }
}

public extension TrainingLevel {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .beginner: language.pick(zh: "刚开始", en: "new to training")
        case .intermediate: language.pick(zh: "练过一阵", en: "some experience")
        case .advanced: language.pick(zh: "长期训练", en: "experienced")
        }
    }
}

public extension ExercisePurpose {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .warmup: language.pick(zh: "热身", en: "warm-up")
        case .strength: language.pick(zh: "力量", en: "strength")
        case .stretch: language.pick(zh: "拉伸", en: "stretch")
        case .mobility: language.pick(zh: "活动度", en: "mobility")
        }
    }
}

public extension SkipReason {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .noTime: language.pick(zh: "没时间", en: "no time")
        case .tooHard: language.pick(zh: "太累", en: "too hard")
        case .pain: language.pick(zh: "疼", en: "pain")
        case .noEquipment: language.pick(zh: "没器械", en: "no equipment")
        case .other: language.pick(zh: "其他", en: "other")
        }
    }
}

public extension EffectivePlanBrief {
    func weekdayText(in language: CoreLanguage) -> String {
        weekdays.map { $0.name(in: language) }
            .joined(separator: language.pick(zh: "、", en: ", "))
    }

    func equipmentText(in language: CoreLanguage) -> String {
        equipment.map { $0.name(in: language) }
            .joined(separator: language.pick(zh: "、", en: ", "))
    }
}

public extension PlanSource {
    func name(in language: CoreLanguage) -> String {
        switch self {
        case .generated: language.pick(zh: "本地生成", en: "built on device")
        case .ai: language.pick(zh: "AI 生成", en: "AI generated")
        case .pasteJSON, .pasteText: language.pick(zh: "导入", en: "imported")
        case .manual: language.pick(zh: "手动创建", en: "created by hand")
        }
    }
}


public extension ExercisePrescription {
    /// 计划里存的是中文名（AI 生成的可能是任何语言），展示以动作库为准。
    func displayName(in language: CoreLanguage) -> String {
        ExerciseLibrary.entry(for: catalogId)?.name(in: language) ?? name
    }
}

/// 提案说明句里点名的那几个动作。数据里存的是中文，展示按库里的英文。
func localizedNames(_ changes: [PlanProposal.Change], in language: CoreLanguage) -> String {
    changes
        .map { $0.displayName(in: language) }
        .joined(separator: language.pick(zh: "、", en: ", "))
}

public extension PlanProposal.Change {
    func displayName(in language: CoreLanguage) -> String {
        ExerciseLibrary.entry(for: itemId)?.name(in: language) ?? name
    }

    /// 变更行（「深蹲 4 组 → 2 组」）。数据层的单位也要跟着语言走。
    func summary(in language: CoreLanguage) -> String {
        let name = ExerciseLibrary.entry(for: itemId)?.name(in: language) ?? name
        if field == .exercise {
            let to = toName.map { ExerciseLibrary.entry(for: toId ?? "")?.name(in: language) ?? $0 }
            return "\(name) → \(to ?? language.pick(zh: "换一个", en: "something else"))"
        }
        let unit = language.pick(zh: unit, en: Self.englishUnit(field))
        return "\(name) \(Self.number(fromValue)) \(unit) → \(Self.number(toValue)) \(unit)"
    }

    private static func englishUnit(_ field: Field) -> String {
        switch field {
        case .reps: "reps"
        case .hold: "sec"
        case .sets: "sets"
        case .load: "kg"
        case .exercise: ""
        }
    }

    private static func number(_ value: Double) -> String {
        value == value.rounded() ? "\(Int(value))" : String(format: "%.1f", value)
    }
}

public extension PlanProposal {
    func headline(in language: CoreLanguage) -> String {
        if changes.count == 1, droppedItemIds.isEmpty {
            return changes[0].summary(in: language)
        }
        if changes.isEmpty == false, droppedItemIds.isEmpty == false {
            return language.pick(
                zh: "\(changes.count) 个动作变轻，去掉 \(droppedItemIds.count) 个",
                en: "\(changes.count) exercises get lighter, \(droppedItemIds.count) dropped"
            )
        }
        if changes.isEmpty, droppedItemIds.isEmpty == false {
            return language.pick(
                zh: "去掉 \(droppedItemIds.count) 个动作",
                en: "\(droppedItemIds.count) exercises dropped"
            )
        }
        return language.pick(
            zh: "\(changes.count) 个动作有变化",
            en: "\(changes.count) exercises change"
        )
    }
}
