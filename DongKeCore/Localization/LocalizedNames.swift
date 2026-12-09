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
