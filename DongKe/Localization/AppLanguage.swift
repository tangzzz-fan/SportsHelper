import Foundation
import DongKeCore

/// UI 层唯一决定「现在用哪种语言」的地方。
///
/// Core 用显式参数（`CoreLanguage`），因为那 1200 条单测不该跟着宿主机语言漂；
/// UI 只有运行期一个答案，所以集中在这里读一次。
enum AppLanguage {
    static var current: CoreLanguage {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        return code.lowercased().hasPrefix("zh") ? .zhHans : .en
    }

    static var isEnglish: Bool {
        current == .en
    }

    /// 数据层的文案：Core 生成的计划标题、星期名、微剂量理由都走这里。
    static func text(_ zh: String, _ en: String) -> String {
        isEnglish ? en : zh
    }

    static var listSeparator: String {
        text("、", ", ")
    }

    static var clauseSeparator: String {
        text("；", "; ")
    }

    /// 英文的复数只有两种形态，为它上 String Catalog 的 plural 变体不值：
    /// 这里一并处理「1 week ago / 2 weeks ago」和中文的「2 周前」。
    static func weeksAgo(_ weeks: Int) -> String {
        guard weeks > 0 else { return text("本周", "this week") }
        guard isEnglish else { return "\(weeks) 周前" }
        return weeks == 1 ? "1 week ago" : "\(weeks) weeks ago"
    }

    /// 「1 set / 6 sets」。中文没有单复数，英文有——这类量词一律走这里。
    static func sets(_ count: Int) -> String {
        guard isEnglish else { return "\(count) 组" }
        return count == 1 ? "1 set" : "\(count) sets"
    }

    /// 「1 day / 3 days」。记录页的「连续」用它，别让英文显示成 `1 days`。
    static func streakDays(_ days: Int) -> String {
        guard isEnglish else { return "\(days) 天" }
        return days == 1 ? "1 day" : "\(days) days"
    }

    /// 日期用模板而不是写死格式：中文是「12 月 10 日」，英文是「Dec 10」。
    static func dateText(_ date: Date, template: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: isEnglish ? "en_US" : "zh_CN")
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter.string(from: date)
    }
}

extension ExercisePrescription {
    /// 计划里的动作名存在数据里（AI 生成时可能是中文），展示一律以动作库为准。
    var displayName: String {
        ExerciseLibrary.entry(for: catalogId)?.localizedName ?? name
    }
}

extension ExerciseEntry {
    var localizedName: String { name(in: AppLanguage.current) }
    var localizedCues: [String] { cues(in: AppLanguage.current) }
    var localizedMistakes: [String] { mistakes(in: AppLanguage.current) }
    var localizedRegressionName: String { regressionName(in: AppLanguage.current) }
    var localizedTagText: String { tagText(in: AppLanguage.current) }
    var localizedPrimaryMuscleText: String { primaryMuscleText(in: AppLanguage.current) }
}

extension String {
    /// 词表里的英文是全小写（`quads`），行首标签要首字母大写。
    var capitalizedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }
}
