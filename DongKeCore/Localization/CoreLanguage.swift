import Foundation

/// Core 的展示语言。
///
/// 语言一律从参数进来，不从 `Locale.current` 里偷偷读：单测与后台任务都不该随宿主机
/// 语言漂。`current` 只在 App 装配处用一次。
public enum CoreLanguage: String, CaseIterable, Sendable {
    case zhHans
    case en

    public static let fallback: CoreLanguage = .zhHans

    public init(locale: Locale) {
        switch locale.language.languageCode {
        case .english: self = .en
        default: self = .fallback
        }
    }

    public static var current: CoreLanguage { CoreLanguage(locale: .current) }

    /// 二选一文案。Core 不引资源包：动作库与播报词表本来就在代码里，
    /// 走 xcstrings 反而让 1000 多条单测依赖宿主机语言。
    public func pick(zh: String, en: String) -> String {
        self == .en ? en : zh
    }
}
