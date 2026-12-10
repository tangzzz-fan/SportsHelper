import Foundation
import DongKeCore

/// 当前生效的计划：没导入过就按档案现生成，减载周再叠一层。
///
/// AppShell 和 `WatchIntentInbox` 都要这一份。后者可能在 App 还没建视图时
/// 被 WCSession 唤起，拿不到 `@Environment`，所以不能把这段逻辑留在 View 里。
@MainActor
enum ActivePlanProvider {
    static func raw(planStore: PlanStore, profileStore: ProfileStore) -> WorkoutPlan {
        let plan = planStore.plan ?? PlanGenerator.makePlan(profile: profileStore.profile ?? UserProfile(), language: AppLanguage.current)
        // 计划里的动作名是生成时的语言快照：英文界面下统一投影一次，
        // 否则老计划会在计划页、训练页、剂量建议里露出中文。
        return PlanLocalization.localized(plan, language: AppLanguage.current)
    }

    static func current(
        planStore: PlanStore,
        profileStore: ProfileStore,
        deloadEnabled: Bool,
        on date: Date = Date()
    ) -> WorkoutPlan {
        DeloadWeek.applied(
            to: raw(planStore: planStore, profileStore: profileStore),
            on: date,
            enabled: deloadEnabled
        )
    }
}
