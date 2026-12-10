import Foundation

public struct DoseContext: Sendable {
    public var plan: WorkoutPlan
    public var logs: [SetLog]
    public var memory: ProposalMemory
    public var sessionStarts: [Date]
    public var asked: Bool
    public var now: Date
    public var calendar: Calendar
    /// 家里的重量档位。加量提案只落在买得到的重量上。
    public var rack: LoadRack
    /// 提案说明句的语言。只在「生成那一刻」用得到，落库后就是快照。
    public var language: CoreLanguage

    public init(
        plan: WorkoutPlan,
        logs: [SetLog],
        memory: ProposalMemory = .empty,
        sessionStarts: [Date] = [],
        asked: Bool = false,
        now: Date = Date(),
        calendar: Calendar = Calendar(identifier: .gregorian),
        rack: LoadRack = .step25,
        language: CoreLanguage = .zhHans
    ) {
        self.plan = plan
        self.logs = logs
        self.memory = memory
        self.sessionStarts = sessionStarts
        self.asked = asked
        self.now = now
        self.calendar = calendar
        self.rack = rack
        self.language = language
    }
}
