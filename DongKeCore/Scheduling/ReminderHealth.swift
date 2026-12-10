import Foundation

public enum ReminderAuthorization: String, Equatable, Sendable {
    case notDetermined
    case denied
    case authorized
    case provisional
    case ephemeral
}

public enum ReminderHealth: Equatable, Sendable {
    case ok
    case disabled
    case denied
    case notDetermined
    case incomplete(missing: Int)

    public var needsAttention: Bool {
        self != .ok
    }

    /// 中文原文，老调用点与既有测试直接用这个。
    public var message: String { message(in: .zhHans) }

    /// 英文界面要传 `AppLanguage.current`，否则今日页的提醒条会露中文。
    public func message(in language: CoreLanguage) -> String {
        switch self {
        case .ok:
            ""
        case .disabled:
            language.pick(zh: "训练提醒已关闭，到点不会响", en: "Training reminders are off — nothing will ring")
        case .denied:
            language.pick(zh: "通知权限被拒绝，到点不会提醒", en: "Notifications are blocked — no reminder will arrive")
        case .notDetermined:
            language.pick(zh: "还没开启通知权限", en: "Notifications aren’t enabled yet")
        case let .incomplete(missing):
            language.pick(
                zh: "计划里有 \(missing) 天没有排上提醒",
                en: "\(missing) training day(s) have no reminder scheduled"
            )
        }
    }

    public var actionTitle: String { actionTitle(in: .zhHans) }

    public func actionTitle(in language: CoreLanguage) -> String {
        switch self {
        case .ok:
            ""
        case .disabled:
            language.pick(zh: "去开启", en: "Turn on")
        case .denied:
            language.pick(zh: "去系统设置", en: "Open Settings")
        case .notDetermined:
            language.pick(zh: "开启提醒", en: "Enable")
        case .incomplete:
            language.pick(zh: "重新排程", en: "Reschedule")
        }
    }
}

public enum ReminderHealthEvaluator {
    public static func evaluate(
        settingsEnabled: Bool,
        authorization: ReminderAuthorization,
        scheduledCount: Int,
        trainingDays: Int
    ) -> ReminderHealth {
        guard trainingDays > 0 else { return .ok }
        guard settingsEnabled else { return .disabled }
        switch authorization {
        case .denied:
            return .denied
        case .notDetermined:
            return .notDetermined
        case .authorized, .provisional, .ephemeral:
            break
        }
        let missing = trainingDays - scheduledCount
        return missing > 0 ? .incomplete(missing: missing) : .ok
    }
}
