import Foundation

/// 微剂量在手表上的只读镜像。
///
/// 它**不是会话**：没有 `sessionId`、不进账本、不算一次训练（ADR-0006 的分账）。
/// 因此也绝不能塞进 `WatchContext`——会话还原会把它当训练反推出假会话。
public struct MicroDoseMirror: Codable, Equatable, Sendable {
    public enum Phase: String, Codable, Sendable {
        case working
        case rest
    }

    public var catalogId: String
    public var name: String
    /// 1 基，和用户看到的「第 N 组」一致。
    public var setIndex: Int
    public var setCount: Int
    public var phase: Phase
    /// 这一小段（做 40 秒 / 组间 20 秒）的结束时刻，按绝对时间算。
    public var endAt: Date
    /// 这一小段的总时长，环的分母。
    public var totalSeconds: Int
    /// 手机发出这一帧的时刻。仅用于排查，不参与判定。
    public var updatedAt: Date

    public init(
        catalogId: String,
        name: String,
        setIndex: Int,
        setCount: Int,
        phase: Phase,
        endAt: Date,
        totalSeconds: Int,
        updatedAt: Date
    ) {
        self.catalogId = catalogId
        self.name = name
        self.setIndex = setIndex
        self.setCount = setCount
        self.phase = phase
        self.endAt = endAt
        self.totalSeconds = totalSeconds
        self.updatedAt = updatedAt
    }

    public var isResting: Bool { phase == .rest }
}

/// iPhone 发给 Watch 的「当前活动」，替代过去只能覆盖、不能清空的训练快照。
///
/// 载荷带判别位而不是靠「有没有字段」猜：否则「没有活动」和「字段解不出」
/// 会长得一样，最后又退回到把旧快照的终态一直画着。
public struct WatchActivity: Codable, Equatable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case idle
        case workout
        case microDose
        /// 免费额度用完：手机那边训练照常进行，手表只停下来请用户去 iPhone 升级。
        case proRequired
    }

    public var kind: Kind
    public var workout: WatchContext?
    public var microDose: MicroDoseMirror?
    /// 被拦下的时刻。没有时间兜底，这句提示会一直挂在表盘上。
    public var proRequiredAt: Date?

    public init(
        kind: Kind,
        workout: WatchContext? = nil,
        microDose: MicroDoseMirror? = nil,
        proRequiredAt: Date? = nil
    ) {
        self.kind = kind
        self.workout = workout
        self.microDose = microDose
        self.proRequiredAt = proRequiredAt
    }

    /// 现在没有任何活动。已结束、今天没练、微剂量做完或中途关掉，都发这个。
    public static let idle = WatchActivity(kind: .idle)

    public static func workout(_ context: WatchContext) -> WatchActivity {
        WatchActivity(kind: .workout, workout: context)
    }

    public static func microDose(_ mirror: MicroDoseMirror) -> WatchActivity {
        WatchActivity(kind: .microDose, microDose: mirror)
    }

    public static func proRequired(at moment: Date) -> WatchActivity {
        WatchActivity(kind: .proRequired, proRequiredAt: moment)
    }

    /// 老版本的载荷只有 `context` 键。升级瞬间两边可能不同版本，
    /// 解成训练活动，不要让它变成「没有活动」。
    public static func legacyContext(_ data: Data) -> WatchActivity? {
        (try? JSONDecoder().decode(WatchContext.self, from: data)).map(workout)
    }

    public var workoutContext: WatchContext? {
        kind == .workout ? workout : nil
    }
}

/// 手表这一帧实际要画什么。`idle` 是正常态，不是异常态。
public enum WatchDisplay: Equatable, Sendable {
    case idle
    case workout(WatchContext)
    case microDose(MicroDoseMirror)
    case proRequired
}

public enum WatchActivityResolver {
    /// 相位切换的宽限。手机每推进一组才重发一帧，中间有几百毫秒空窗；
    /// 没有宽限就会在每个相位交界闪一下待机页。
    public static let microDoseGrace: TimeInterval = 90

    /// 升级引导页挂多久。半小时足够用户掏手机，又不至于把一句话挂一整天。
    public static let proRequiredGrace: TimeInterval = 1800

    /// 通道只能传「最后一次快照」，所以「现在还有没有活动」必须由时间兜底：
    /// 跨天、已结束、越界、过期，一律回落待机。
    public static func display(
        _ activity: WatchActivity?,
        now: Date,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> WatchDisplay {
        guard let activity else { return .idle }
        switch activity.kind {
        case .idle:
            return .idle
        case .workout:
            guard let context = activity.workout, isLive(context, now: now, calendar: calendar) else {
                return .idle
            }
            return .workout(context)
        case .microDose:
            guard let dose = activity.microDose,
                  dose.setCount > 0,
                  (1...dose.setCount).contains(dose.setIndex),
                  dose.totalSeconds > 0
            else {
                return .idle
            }
            // 手机不在了（被杀、断连），环会永远停在 00:00——超过宽限直接收起。
            guard now <= dose.endAt.addingTimeInterval(microDoseGrace) else { return .idle }
            return .microDose(dose)
        case .proRequired:
            guard let moment = activity.proRequiredAt,
                  now <= moment.addingTimeInterval(proRequiredGrace)
            else {
                return .idle
            }
            return .proRequired
        }
    }

    /// 这份上下文现在还算「正在进行、可以接手」吗。
    public static func isLive(
        _ context: WatchContext,
        now: Date,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> Bool {
        context.checkpoint.status == .inProgress
            && WorkoutResumePolicy.canResume(context.checkpoint, now: now, calendar: calendar)
    }

    /// 本地活动（微剂量）结束后该发什么：还有今天进行中的训练就回到它，否则待机。
    /// 判据来自磁盘上那份上下文，不能用内存副本——手机被系统杀掉再打开，内存里早没了。
    public static func afterLocalActivity(
        cached: WatchContext?,
        now: Date,
        calendar: Calendar = Calendar(identifier: .gregorian)
    ) -> WatchActivity {
        guard let cached, isLive(cached, now: now, calendar: calendar) else { return .idle }
        return .workout(cached)
    }
}
