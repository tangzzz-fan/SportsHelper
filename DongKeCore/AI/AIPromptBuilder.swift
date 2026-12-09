import Foundation

public enum AIPromptBuilder {
    public static func makeMessages(
        profile: UserProfile,
        extraNote: String = "",
        receiptSummary: String? = nil,
        language: CoreLanguage = .zhHans
    ) -> [ChatMessage] {
        makeMessages(
            profile: profile,
            brief: PlanBrief(sentence: extraNote),
            receiptSummary: receiptSummary,
            language: language
        )
    }

    public static func makeMessages(
        profile: UserProfile,
        brief: PlanBrief,
        receiptSummary: String? = nil,
        language: CoreLanguage = .zhHans
    ) -> [ChatMessage] {
        [
            ChatMessage(role: .system, content: systemPrompt(language: language)),
            ChatMessage(
                role: .user,
                content: userBrief(
                    profile: profile,
                    brief: brief,
                    receiptSummary: receiptSummary,
                    language: language
                )
            )
        ]
    }

    public static func copyablePrompt(
        profile: UserProfile,
        extraNote: String = "",
        receiptSummary: String? = nil,
        language: CoreLanguage = .zhHans
    ) -> String {
        copyablePrompt(
            profile: profile,
            brief: PlanBrief(sentence: extraNote),
            receiptSummary: receiptSummary,
            language: language
        )
    }

    public static func copyablePrompt(
        profile: UserProfile,
        brief: PlanBrief,
        receiptSummary: String? = nil,
        language: CoreLanguage = .zhHans
    ) -> String {
        makeMessages(profile: profile, brief: brief, receiptSummary: receiptSummary, language: language)
            .map(\.content)
            .joined(separator: "\n\n")
    }

    public static func systemPrompt(language: CoreLanguage = .zhHans) -> String {
        language == .en ? englishSystemPrompt : chineseSystemPrompt
    }

    private static var englishSystemPrompt: String {
        """
        You are a workout plan generator. Output exactly one JSON object: no explanation, no markdown fences.
        Follow this JSON Schema to the letter — same field names, types and enum values:

        \(PlanSchemaJSON.text)

        Hard requirements:
        1 Every field must be present. Use "" for empty strings, [] for empty arrays and 0 for numbers. Never output null.
        2 days always has 7 entries; dayIndex 1-7 maps to Monday-Sunday. Rest days still need a full object with isRestDay true and blocks [].
        3 meta.daysPerWeek must equal the number of days where isRestDay is false.
        4 catalogId must be one of the following — id(name/purposes): \(catalogList(language: .en)). Add the custom_ prefix only when the movement truly is not listed.
        5 Block rules: warmup uses only exercises whose purposes include warm-up, 2-3 of them, 30-60 seconds each; main uses strength exercises; cooldown uses only stretch exercises, 2-3 of them, 30 seconds each. Never put strength work in warmup or cooldown.
        6 A set target is one of three: reps (count), duration_sec (seconds) or distance_m (meters). Use duration_sec for warm-up and stretching.
        7 notes holds the key cue, at most 60 characters — no marketing copy.
        8 Home setting, bodyweight by default; if equipment is needed it must be equipment the user declared.
        """
    }

    private static var chineseSystemPrompt: String {
        """
        你是健身计划生成器。只输出一个 JSON 对象，不要输出解释，不要用 markdown 代码块包裹。
        必须严格遵守下面这份 JSON Schema，字段名、类型、枚举值一字不差：

        \(PlanSchemaJSON.text)

        硬性要求：
        1 所有字段必须出现；没有内容时字符串填空串，数组填 []，数值填 0；禁止出现 null。
        2 days 固定 7 项，dayIndex 1 到 7 对应周一到周日；休息日也要有完整对象，isRestDay 为 true、blocks 为 []。
        3 meta.daysPerWeek 必须等于 isRestDay 为 false 的天数。
        4 catalogId 只能取以下值之一（括号里是名字与用途）：\(catalogList(language: .zhHans))。库里确实没有的动作才用 custom_ 前缀。
        5 区块取词：warmup 只选用途含「热身」的动作，2–3 个，每个 30–60 秒；main 选用途含「力量」的动作；cooldown 只选用途含「拉伸」的动作，2–3 个，每个 30 秒。不要把力量动作放进 warmup 或 cooldown。
        6 单组目标三选一：type 为 reps 时 value 是次数，duration_sec 时是秒数，distance_m 时是米数。热身与拉伸用 duration_sec。
        7 notes 写动作要点，不超过 60 字，不要写营销文案。
        8 居家场景，默认无器械；需要器械时必须使用用户已声明的器械。
        """
    }

    public static func userBrief(
        profile: UserProfile,
        extraNote: String,
        language: CoreLanguage = .zhHans
    ) -> String {
        userBrief(profile: profile, brief: PlanBrief(sentence: extraNote), language: language)
    }

    public static func userBrief(
        profile: UserProfile,
        brief: PlanBrief,
        receiptSummary: String? = nil,
        language: CoreLanguage = .zhHans
    ) -> String {
        language == .en
            ? englishUserBrief(profile: profile, brief: brief, receiptSummary: receiptSummary)
            : chineseUserBrief(profile: profile, brief: brief, receiptSummary: receiptSummary)
    }

    private static func englishUserBrief(
        profile: UserProfile,
        brief: PlanBrief,
        receiptSummary: String?
    ) -> String {
        let effective = brief.resolved(against: profile)
        var lines: [String] = []
        lines.append(
            "Height \(profile.heightCm) cm, weight \(weightText(profile.weightKg)) kg, age \(profile.age), sex \(profile.sex.name(in: .en))."
        )
        let sentence = brief.sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        lines.append(
            sentence.isEmpty
                ? "No extra description this time — generate from the profile."
                : "Generate from the user's own words this time; anything they did not mention follows the profile."
        )
        lines.append("Goal: \(effective.goal.name(in: .en)); level: \(profile.level.name(in: .en)).")
        lines.append(
            "Training days: \(effective.weekdayText(in: .en)), \(effective.daysPerWeek) days a week; about \(effective.sessionMinutes) minutes per session."
        )
        lines.append("Available equipment: \(effective.equipmentText(in: .en)).")
        if effective.focus.isEmpty == false {
            lines.append("Focus this cycle: \(effective.focus.joined(separator: ", ")).")
        }
        let injuries = effective.injuries.trimmingCharacters(in: .whitespacesAndNewlines)
        if injuries.isEmpty == false {
            lines.append("Injury limits (must not be ignored): \(injuries).")
        }
        if effective.avoid.isEmpty == false {
            lines.append("Also avoid this time: \(effective.avoid.joined(separator: ", ")).")
        }
        lines.append(
            "Hard limits: at most \(effective.maxExercises) exercises per day, at most \(effective.maxSets) sets in total, estimated session length within ±15% of \(effective.sessionMinutes) minutes; meta.daysPerWeek must equal \(effective.daysPerWeek)."
        )
        if sentence.isEmpty == false {
            lines.append("User's words: \(sentence).")
        }
        if let summary = receiptSummary?.trimmingCharacters(in: .whitespacesAndNewlines), summary.isEmpty == false {
            lines.append("Actual logs from the last 4 weeks (the user's own records; use them to correct anything above that is off):")
            lines.append(summary)
        }
        lines.append("Generate one week of training that satisfies the above.")
        return lines.joined(separator: "\n")
    }

    private static func chineseUserBrief(
        profile: UserProfile,
        brief: PlanBrief,
        receiptSummary: String?
    ) -> String {
        let effective = brief.resolved(against: profile)
        var lines: [String] = []
        let weight = weightText(profile.weightKg)
        lines.append("身高 \(profile.heightCm) cm，体重 \(weight) kg，年龄 \(profile.age) 岁，性别 \(profile.sex.chineseName)。")

        let sentence = brief.sentence.trimmingCharacters(in: .whitespacesAndNewlines)
        if sentence.isEmpty {
            lines.append("本次没有额外描述，按档案生成。")
        } else {
            lines.append("本次按用户原话生成；原话没提到的部分沿用档案。")
        }

        lines.append("目标：\(effective.goal.chineseName)；水平：\(profile.level.chineseName)。")
        lines.append("每周可训练：\(effective.weekdayText)，共 \(effective.daysPerWeek) 天；每次约 \(effective.sessionMinutes) 分钟。")
        lines.append("可用器械：\(effective.equipmentText)。")

        if effective.focus.isEmpty == false {
            lines.append("重点部位：\(effective.focus.joined(separator: "、"))。")
        }

        let injuries = effective.injuries.trimmingCharacters(in: .whitespacesAndNewlines)
        if injuries.isEmpty == false {
            lines.append("伤病限制（不可忽略）：\(injuries)。")
        }
        if effective.avoid.isEmpty == false {
            lines.append("本次额外避开：\(effective.avoid.joined(separator: "、"))。")
        }

        lines.append("硬约束：每天动作数不超过 \(effective.maxExercises) 个，总组数不超过 \(effective.maxSets) 组，估算时长落在 \(effective.sessionMinutes) 分钟的 ±15% 内；meta.daysPerWeek 必须等于 \(effective.daysPerWeek)。")
        if sentence.isEmpty == false {
            lines.append("用户原话：\(sentence)。")
        }
        if let summary = receiptSummary?.trimmingCharacters(in: .whitespacesAndNewlines), summary.isEmpty == false {
            lines.append("最近 4 周的实际执行记录（用户自己的记录，用它修正上面档案里不准的地方）：")
            lines.append(summary)
        }
        lines.append("请按以上条件生成一周计划。")
        return lines.joined(separator: "\n")
    }

    private static func catalogList(language: CoreLanguage) -> String {
        ExerciseLibrary.all
            .map { entry in
                let purposes = ExercisePurpose.allCases
                    .filter { entry.purposes.contains($0) }
                    .map { $0.name(in: language) }
                    .joined(separator: language.pick(zh: "、", en: "/"))
                return "\(entry.id)(\(entry.name(in: language))/\(purposes))"
            }
            .joined(separator: language.pick(zh: "，", en: ", "))
    }

    private static func weightText(_ weight: Double) -> String {
        weight == weight.rounded() ? String(Int(weight)) : String(format: "%.1f", weight)
    }
}
