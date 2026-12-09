import Foundation

enum A11y {
    enum Onboarding {
        static let next = "onboarding.next"
        static let skip = "onboarding.skip"
    }

    enum Today {
        static let start = "today.start"
        static let resume = "today.resume"
        static let settings = "today.settings"
        static let title = "today.title"
        static let reminderBanner = "today.reminderBanner"
        static let skipToday = "today.skipToday"
        static let undoSkipToday = "today.undoSkipToday"
        static let alreadyDone = "today.alreadyDone"
        static let microDose = "today.microDose"
        static let deloadNote = "today.deloadNote"
        static func shortSession(_ minutes: Int) -> String { "today.short.\(minutes)" }
    }

    enum Workout {
        static let close = "workout.close"
        static let completeSet = "workout.completeSet"
        static let skipSet = "workout.skipSet"
        static let end = "workout.end"
        static let weeklyProgress = "workout.weeklyProgress"
        static let cues = "workout.cues"
        static let setCountdown = "workout.setCountdown"
        static let downgrade = "workout.downgrade"
        static let downgradeHalf = "workout.downgrade.half"
        static func bonusReps(_ value: Int) -> String { "workout.bonus.\(value)" }
        static func effort(_ level: Int) -> String { "workout.effort.\(level)" }
        static let skipReasonNoTime = "workout.skipReason.noTime"
        static let skipRest = "workout.rest.skip"
        static let addExtraSet = "workout.extra.add"
        static let undoExtraSet = "workout.extra.undo"
        static let extraQueued = "workout.extra.queued"
        static let recordCelebration = "workout.record.celebration"
        static let summaryTitle = "workout.summary.title"
        static let loadAdjust = "workout.load.adjust"
        static let loadMinus = "workout.load.minus"
        static let loadPlus = "workout.load.plus"
        static let loadDone = "workout.load.done"
        static let swapEntry = "workout.swap.entry"
        static func swapOption(_ id: String) -> String { "workout.swap.\(id)" }
    }

    enum Summary {
        static let done = "summary.done"
        static let completion = "summary.completion"
        static let narrative = "summary.narrative"
        static let copyReceipt = "summary.receipt.copy"
        static let receiptCopy = "summary.receipt.confirm"
    }

    enum Import {
        static let editor = "import.editor"
        static let parse = "import.parse"
        static let save = "import.save"
        static let aiSentence = "import.ai.sentence"
        static let diffCard = "import.diff.card"
        static let newVersionToggle = "import.diff.newVersion"
        static let aiGenerate = "import.ai.generate"
        static let aiReceiptToggle = "import.ai.receipt.toggle"
        static let aiReceiptPreview = "import.ai.receipt.preview"
        static let briefConfirm = "import.brief.confirm"
        static let briefCancel = "import.brief.cancel"
        static let voiceStart = "import.voice.start"
        static let voiceStop = "import.voice.stop"
        static let voiceCancel = "import.voice.cancel"
        static let voiceSettings = "import.voice.settings"
        static let voiceOnlineAccept = "import.voice.online.accept"
        static let voiceOnlineDecline = "import.voice.online.decline"
        static let voiceHint = "import.voice.hint"
        static let sorePart = "import.sorePart"
        static let safetyNotice = "import.safety.notice"
        static let safetyRelief = "import.safety.relief"
        static let medicalNotice = "import.medical.notice"
    }

    enum Plan {
        static let importPlan = "plan.import"
        static let title = "plan.title"
        static let dayRow = "plan.day"
        static let dayDetailDone = "plan.day.done"
        static let itemRow = "plan.item"
        static let aiEntry = "plan.ai.entry"
        static let safetyNotice = "plan.safety.notice"
        static let originNotice = "plan.origin.notice"
        static let originBadge = "plan.origin.badge"
        static let deloadBadge = "plan.deload.badge"
        static let adjustEntry = "plan.adjust.entry"
        static let adjustReceipt = "plan.adjust.receipt"
        static let adjustApply = "plan.adjust.apply"
        static let adjustConfirm = "plan.adjust.confirm"
        static let adjustPreview = "plan.adjust.preview"
    }

    enum History {
        static let weekChart = "history.weekChart"
        static let weekRecords = "history.weekRecords"
        static let calibration = "history.calibration"
    }

    enum Settings {
        static let reminderToggle = "settings.reminderToggle"
        static let reminderNudgeAccept = "settings.reminderNudge.accept"
        static let reminderNudgeDismiss = "settings.reminderNudge.dismiss"
        static let scheduledCount = "settings.scheduledCount"
        static let voiceToggle = "settings.voiceToggle"
        static let largeTextToggle = "settings.largeTextToggle"
        static let deloadToggle = "settings.deloadToggle"
        static let rackRow = "settings.rackRow"
        static let rackAdjustable = "settings.rack.adjustable"
        static let rackFixed = "settings.rack.fixed"
        static let rackStep = "settings.rack.step"
        static let rackSave = "settings.rack.save"
        static let healthNotice = "settings.healthNotice"
        static let healthNoticeEntry = "settings.healthNotice.entry"
        static let countersEntry = "settings.counters.entry"
        static let proCard = "settings.proCard"
        static let proUpgrade = "settings.pro.upgrade"
        static let proRestore = "settings.pro.restore"
        static let proManage = "settings.pro.manage"
        static let done = "settings.done"
        static let erase = "settings.erase"
    }

    enum Paywall {
        static let root = "paywall.root"
        static let title = "paywall.title"
        static let headline = "paywall.headline"
        static let close = "paywall.close"
        static let purchase = "paywall.purchase"
        static let restore = "paywall.restore"
        static let offerCode = "paywall.offerCode"
        static let finePrint = "paywall.finePrint"
        static let loading = "paywall.loading"
        static let failure = "paywall.failure"
        static let retry = "paywall.retry"
        /// 免费额度只剩最后一次时，在按钮下方那一行提示。
        static let remainingHint = "paywall.remainingHint"
        static func plan(_ id: String) -> String { "paywall.plan.\(id)" }
    }
}
