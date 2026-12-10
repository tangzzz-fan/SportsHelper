import Foundation
import UserNotifications
import os
import DongKeCore

private let notificationLog = Logger(subsystem: "app.dongke.ios", category: "notifications")

@MainActor
protocol RestNotificationScheduling: AnyObject {
    func scheduleRestEnd(dayIndex: Int, sessionId: UUID, endsAt: Date, nextTitle: String)
    func cancelRestEnd()
}

@MainActor
@Observable
final class NotificationService: RestNotificationScheduling {
    static let shared = NotificationService()

    let router = NotificationRouter()

    private let center = UNUserNotificationCenter.current()
    private let prefix = "dk.plan."

    private(set) var status: UNAuthorizationStatus = .notDetermined
    private(set) var scheduledCount = 0

    private init() {
        center.delegate = router
        center.setNotificationCategories(NotificationCategoryRegistry.all())
    }

    var statusText: String {
        switch status {
        case .authorized, .provisional, .ephemeral: String(localized: "已允许")
        case .denied: String(localized: "已拒绝")
        case .notDetermined: String(localized: "未决定")
        @unknown default: String(localized: "未知")
        }
    }

    var reminderAuthorization: ReminderAuthorization {
        switch status {
        case .authorized: .authorized
        case .provisional: .provisional
        case .ephemeral: .ephemeral
        case .denied: .denied
        case .notDetermined: .notDetermined
        @unknown default: .notDetermined
        }
    }

    func refreshStatus() async {
        let settings = await center.notificationSettings()
        status = settings.authorizationStatus
        let pending = await center.pendingNotificationRequests()
        scheduledCount = pending.filter { $0.identifier.hasPrefix(prefix) }.count
    }

    func requestAuthorization() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
        await refreshStatus()
    }

    #if DEBUG
    func requestProvisionalForTesting() async {
        _ = try? await center.requestAuthorization(options: [.provisional, .alert, .sound])
        await refreshStatus()
    }
    #endif

    func reschedule(plan: WorkoutPlan, settings: ReminderSettings) async {
        let existing = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(prefix) }
        center.removePendingNotificationRequests(withIdentifiers: existing)

        guard settings.enabled else {
            await refreshStatus()
            return
        }

        for spec in ReminderPlanBuilder.build(
            plan: plan,
            settings: settings,
            now: Date(),
            language: AppLanguage.current
        ) {
            let content = UNMutableNotificationContent()
            content.title = spec.title
            content.body = spec.body
            content.sound = settings.soundEnabled ? .default : nil
            content.categoryIdentifier = NotificationCategory.workout
            content.interruptionLevel = Self.interruptionLevel(for: spec.urgency)
            content.userInfo = ReminderPayload.userInfo(
                weekday: spec.weekday,
                dayIndex: spec.dayIndex,
                planRevision: spec.planRevision
            )

            let trigger = ReminderTrigger.from(spec)
            let components = DateComponents(hour: trigger.hour, minute: trigger.minute, weekday: trigger.weekday)
            let request = UNNotificationRequest(
                identifier: spec.id,
                content: content,
                trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: true)
            )
            await add(request)
        }

        await refreshStatus()
    }

    func scheduleRestEnd(dayIndex: Int, sessionId: UUID, endsAt: Date, nextTitle: String) {
        Task { await scheduleRestEndNow(dayIndex: dayIndex, sessionId: sessionId, endsAt: endsAt, nextTitle: nextTitle) }
    }

    func cancelRestEnd() {
        Task { await cancelRestEndNow() }
    }

    func removeAllOwned() async {
        let identifiers = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(prefix) || $0.hasPrefix(RestNotificationBuilder.prefix) }
        guard identifiers.isEmpty == false else {
            await refreshStatus()
            return
        }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        await refreshStatus()
    }

    private func scheduleRestEndNow(dayIndex: Int, sessionId: UUID, endsAt: Date, nextTitle: String) async {
        await cancelRestEndNow()
        let spec = RestNotificationBuilder.make(
            dayIndex: dayIndex,
            sessionId: sessionId,
            endsAt: endsAt,
            nextTitle: nextTitle
        )
        let seconds = spec.fireAt.timeIntervalSinceNow
        guard seconds > 1 else { return }

        let content = UNMutableNotificationContent()
        content.title = spec.title
        content.body = spec.body
        content.sound = .default
        // 不带 `workout` 分类：那个分类挂着「已开始」动作，休息中弹出会被点成开新会话。
        content.interruptionLevel = Self.interruptionLevel(for: spec.urgency)
        content.userInfo = ReminderPayload.userInfo(dayIndex: spec.dayIndex)

        let request = UNNotificationRequest(
            identifier: spec.identifier,
            content: content,
            trigger: UNTimeIntervalNotificationTrigger(timeInterval: seconds, repeats: false)
        )
        await add(request)
        await refreshStatus()
    }

    /// 时效性要靠 entitlement（iOS App ID 上开 Time Sensitive Notifications）。
    /// 没开时 `add` 会报错——过去用 `try?` 吞掉，症状是「通知就是不响」查不出原因。
    private func add(_ request: UNNotificationRequest) async {
        do {
            try await center.add(request)
        } catch {
            notificationLog.error(
                "通知排程失败 \(request.identifier, privacy: .public): \(String(describing: error), privacy: .public)"
            )
        }
    }

    /// Core 只回答「要不要时效性」，系统级别由这里翻译一次。
    private static func interruptionLevel(for urgency: NotificationUrgency) -> UNNotificationInterruptionLevel {
        urgency.requestsTimeSensitiveDelivery ? .timeSensitive : .active
    }

    private func cancelRestEndNow() async {
        let identifiers = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(RestNotificationBuilder.prefix) }
        guard identifiers.isEmpty == false else { return }
        center.removePendingNotificationRequests(withIdentifiers: identifiers)
        await refreshStatus()
    }
}
