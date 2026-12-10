import Foundation

/// 计划里动作名的**展示投影**。
///
/// 动作名是生成（或导入）那一刻的语言快照：老计划、示例计划都是中文。
/// 英文界面下直接显示会出现「深蹲 4 sets → 2 sets」这种混排，所以读取计划时
/// 按当前语言投影一次。中文界面原样返回——不让英文导入计划的动作名被改写。
public enum PlanLocalization {
    public static func localized(_ plan: WorkoutPlan, language: CoreLanguage) -> WorkoutPlan {
        guard language == .en else { return plan }
        var copy = plan
        copy.days = plan.days.map { day in
            var localizedDay = day
            localizedDay.blocks = day.blocks.map { block in
                var localizedBlock = block
                localizedBlock.items = block.items.map { item in
                    var localizedItem = item
                    localizedItem.name = name(for: item, language: language)
                    return localizedItem
                }
                return localizedBlock
            }
            return localizedDay
        }
        return copy
    }

    public static func name(for item: ExercisePrescription, language: CoreLanguage) -> String {
        guard language == .en,
              item.name.unicodeScalars.contains(where: { (0x4E00...0x9FFF).contains($0.value) }),
              let entry = ExerciseLibrary.entry(for: item.catalogId)
        else {
            return item.name
        }
        return entry.name(in: .en)
    }
}
