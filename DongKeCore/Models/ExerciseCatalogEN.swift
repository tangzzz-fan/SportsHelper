import Foundation

/// 一个内置动作的英文文案。
public struct ExerciseTextEN: Equatable, Sendable {
    public var name: String
    public var cues: [String]
    public var mistakes: [String]
    public var regressionName: String

    public init(_ name: String, _ cues: [String], _ mistakes: [String], regression: String) {
        self.name = name
        self.cues = cues
        self.mistakes = mistakes
        self.regressionName = regression
    }
}

/// 58 个内置动作的英文覆盖层。
///
/// 不动 `ExerciseEntry` 的签名（那会牵动 58 处调用点），按 `id` 查表：
/// `id` 本来就是英文 `snake_case`，天然可以做键。覆盖率由 `LocalizationCoreTests` 钉死。
public enum ExerciseCatalogEN {
    public static let table: [String: ExerciseTextEN] = lowerTable
        .merging(upperTable) { first, _ in first }
        .merging(coreTable) { first, _ in first }

    public static func text(for id: String) -> ExerciseTextEN? {
        table[id]
    }
}
