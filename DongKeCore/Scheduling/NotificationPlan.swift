import Foundation

/// 通知的投递级别。
///
/// PRD「通知级别」是 P0：训练提醒与休息结束都按时效性投递，以尽量穿透专注模式。
/// 但用户可以在系统设置里单独关掉时效性，关掉之后系统会降级成普通投递——
/// 所以这对我们来说始终是「要求」，不是「保证」。
public enum NotificationUrgency: Sendable, Equatable {
    /// 普通投递。目前没有调用者：PRD 只要求下面两类提醒按时效性投递，
    /// 且明确「出现高频提醒时不该滥用时效性」——真到那天再让新的 kind 用它。
    case standard
    case timeSensitive

    /// App 层据此选系统级别：true → `.timeSensitive`，false → `.active`。
    public var requestsTimeSensitiveDelivery: Bool { self == .timeSensitive }
}

public struct RestEndNotification: Equatable, Sendable {
    public var identifier: String
    public var dayIndex: Int
    public var fireAt: Date
    public var title: String
    public var body: String
    public var urgency: NotificationUrgency

    public init(
        identifier: String,
        dayIndex: Int,
        fireAt: Date,
        title: String,
        body: String,
        urgency: NotificationUrgency = .timeSensitive
    ) {
        self.identifier = identifier
        self.dayIndex = dayIndex
        self.fireAt = fireAt
        self.title = title
        self.body = body
        self.urgency = urgency
    }
}

public enum RestNotificationBuilder {
    public static let prefix = "dk.rest."

    public static func make(
        dayIndex: Int,
        sessionId: UUID,
        endsAt: Date,
        nextTitle: String
    ) -> RestEndNotification {
        RestEndNotification(
            identifier: prefix + sessionId.uuidString.lowercased(),
            dayIndex: dayIndex,
            fireAt: endsAt,
            title: "休息结束",
            body: "\(nextTitle)，接着练"
        )
    }
}

/// 通知分类与动作。iPhone 排程时写进 content，两端都要注册同一份，
/// 否则 Watch 镜像过来的通知上不会出现按钮。
public enum NotificationCategory {
    public static let workout = "dk.workout"
    /// 「已开始」：从通知直接进训练页。
    public static let startTraining = "dk.startTraining"
}

public enum ReminderPayload {
    public static let weekdayKey = "dk.weekday"
    public static let dayIndexKey = "dk.dayIndex"
    public static let planRevisionKey = "dk.planRevision"

    public static func userInfo(weekday: Weekday) -> [String: Int] {
        [weekdayKey: weekday.rawValue]
    }

    /// 每日提醒的完整载荷。三个键一起带，各有各的用处：
    /// - `weekday`：升级前装着的包只认它。留着，别让老版本点不开
    /// - `dayIndex`：新版的落点。不再靠「今天星期几」反推——跨午夜挪过的提醒会推错天
    /// - `planRevision`：判断这条通知是不是计划改版之前排的，Watch 侧据此决定要不要拦
    public static func userInfo(weekday: Weekday, dayIndex: Int, planRevision: Int) -> [String: Int] {
        [
            weekdayKey: weekday.rawValue,
            dayIndexKey: dayIndex,
            planRevisionKey: planRevision,
        ]
    }

    public static func weekday(from userInfo: [AnyHashable: Any]) -> Weekday? {
        if let value = userInfo[weekdayKey] as? Int {
            return Weekday(rawValue: value)
        }
        if let value = userInfo[weekdayKey] as? NSNumber {
            return Weekday(rawValue: value.intValue)
        }
        return nil
    }

    public static func userInfo(dayIndex: Int) -> [String: Int] {
        [dayIndexKey: dayIndex]
    }

    public static func dayIndex(from userInfo: [AnyHashable: Any]) -> Int? {
        if let value = userInfo[dayIndexKey] as? Int {
            return value
        }
        if let value = userInfo[dayIndexKey] as? NSNumber {
            return value.intValue
        }
        return nil
    }

    public static func planRevision(from userInfo: [AnyHashable: Any]) -> Int? {
        if let value = userInfo[planRevisionKey] as? Int {
            return value
        }
        if let value = userInfo[planRevisionKey] as? NSNumber {
            return value.intValue
        }
        return nil
    }
}
