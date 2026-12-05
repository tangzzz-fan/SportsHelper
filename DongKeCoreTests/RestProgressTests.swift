import Foundation
import Testing
@testable import DongKeCore

/// 环形进度要画多少弧：剩余 / 整段。整段会随「+15 秒」一起变长，
/// 所以加时之后弧是往回长一截，而不是直接顶到满圈。
@Suite("休息环的进度")
struct RestProgressTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    @Test("剩一半就画半圈")
    func halfway() {
        let state = RestState.running(endAt: now.addingTimeInterval(30), totalSeconds: 60)
        #expect(RestTimerStateMachine.progress(state, now: now) == 0.5)
    }

    @Test("刚开始是整圈")
    func fullAtStart() {
        let state = RestState.running(endAt: now.addingTimeInterval(60), totalSeconds: 60)
        #expect(RestTimerStateMachine.progress(state, now: now) == 1)
    }

    @Test("走完是空圈")
    func emptyWhenFinished() {
        #expect(RestTimerStateMachine.progress(.finished(totalSeconds: 60), now: now) == 0)
        let overrun = RestState.running(endAt: now.addingTimeInterval(-5), totalSeconds: 60)
        #expect(RestTimerStateMachine.progress(overrun, now: now) == 0)
    }

    @Test("空闲状态没有环")
    func idleHasNoRing() {
        #expect(RestTimerStateMachine.progress(.idle, now: now) == 0)
    }

    @Test("加时之后整段一起变长，弧往回长但不超一整圈")
    func extendGrowsTotal() {
        var state: RestState = .running(endAt: now.addingTimeInterval(30), totalSeconds: 60)
        var effects: [RestEffect] = []
        state = RestTimerStateMachine.reduce(state, .extend(seconds: 15, now: now), &effects)
        // 剩 45 秒，整段 75 秒。
        let progress = RestTimerStateMachine.progress(state, now: now)
        #expect(progress == 0.6)
        #expect(progress <= 1)
    }

    @Test("暂停时按冻结的剩余算")
    func pausedUsesFrozenRemaining() {
        let state = RestState.paused(remaining: 12, totalSeconds: 60)
        #expect(RestTimerStateMachine.progress(state, now: now) == 0.2)
    }

    @Test("整段为 0 时不画，避免除零")
    func zeroTotalDrawsNothing() {
        #expect(RestTimerStateMachine.progress(.finished(totalSeconds: 0), now: now) == 0)
        #expect(RestTimerStateMachine.progress(.running(endAt: now, totalSeconds: 0), now: now) == 0)
    }
}
