#if DEBUG
import Foundation
import DongKeCore

/// 手表走查入口：没有 iPhone 推上下文时，直接往模型里塞一份假活动。
///
/// `DK_WATCH_DEMO=workout|resume|microdose|pro`，只在 DEBUG 生效。
/// 动作名刻意取英文库里最长的一条（28 字符），用来压排版最坏情况。
enum WatchDemo {
    /// 走查模式下画面完全由这里定：缓存与手机的上下文都不能插手。
    static var isRequested: Bool {
        (ProcessInfo.processInfo.environment["DK_WATCH_DEMO"] ?? "").isEmpty == false
    }

    @MainActor
    @discardableResult
    static func applyIfRequested() -> Bool {
        guard let demo = activity() else { return false }
        WatchActivityModel.shared.update(demo)
        return true
    }

    private static func activity() -> WatchActivity? {
        let mode = ProcessInfo.processInfo.environment["DK_WATCH_DEMO"] ?? ""
        let now = Date()
        switch mode {
        case "workout":
            return .workout(context(stepIndex: 0, updatedAt: now))
        case "resume":
            // 「上次没练完」要 stepIndex > 0，且离开超过 `ResumePrompt.defaultThreshold`。
            return .workout(context(stepIndex: 2, updatedAt: now.addingTimeInterval(-11 * 60)))
        case "microdose":
            return .microDose(MicroDoseMirror(
                catalogId: "single_leg_rdl",
                name: "Single-leg Romanian deadlift",
                setIndex: 2,
                setCount: 3,
                phase: .working,
                endAt: now.addingTimeInterval(25),
                totalSeconds: 40,
                updatedAt: now
            ))
        case "pro":
            return .proRequired(at: now)
        default:
            return nil
        }
    }

    private static func context(stepIndex: Int, updatedAt: Date) -> WatchContext {
        let steps: [FlowStep] = (1...3).map { index in
            .set(
                prescriptionId: "demo-rdl",
                setIndex: index,
                target: SetTarget(type: .reps, value: 10, perSide: true),
                restAfterSec: 90
            )
        } + [.finished]
        let checkpoint = WorkoutCheckpoint(
            sessionId: UUID(uuidString: "00000000-0000-4000-8000-0000000000DE")!,
            dayIndex: 0,
            stepIndex: stepIndex,
            totalSteps: steps.count,
            startedAt: updatedAt.addingTimeInterval(-20 * 60),
            updatedAt: updatedAt,
            steps: steps,
            revision: 1
        )
        return WatchContext(
            checkpoint: checkpoint,
            dayTitle: "Lower body strength",
            exercises: [
                "demo-rdl": WatchExerciseInfo(
                    catalogId: "single_leg_rdl",
                    name: "Single-leg Romanian deadlift",
                    setCount: 3,
                    targetText: "10 reps each side",
                    restSec: 90
                )
            ]
        )
    }
}
#endif
