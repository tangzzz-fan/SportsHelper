import SwiftUI
import DongKeCore

struct SettingsSheet: View {
    @Bindable var settingsStore: ReminderSettingsStore
    let plan: WorkoutPlan
    var onRequestAuthorization: () -> Void
    var onReschedule: () -> Void
    var onEraseAll: () -> Void = {}

    @Environment(NotificationService.self) private var notifications
    @Environment(SessionStore.self) private var sessionStore
    @Environment(StoreKitService.self) private var store
    @Environment(FreeUsageStore.self) private var usage
    @Environment(\.modelContext) private var modelContext
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.dismiss) private var dismiss

    @Bindable private var voice = VoiceSettingsStore.shared
    @Bindable private var largeText = LargeTextStore.shared
    @Bindable private var deload = DeloadStore.shared
    @Bindable private var rack = LoadRackStore.shared
    @State private var showRackSheet = false
    @State private var deloadGate = PaywallGate()

    @State private var showEraseConfirm = false
    @State private var showHealthNotice = false
    @State private var showCounters = false
    @State private var isErasing = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    VStack(spacing: 16) {
                        ProSettingsCard()
                        reminderCard
                        statusCard
                        voiceCard
                        largeTextCard
                        rackCard
                        deloadCard
                        healthCard
                        AISettingsCard()
                        aboutCard
                        dangerCard
                    }
                    .padding(16)
                }
                .onAppear {
                    #if DEBUG
                    if ProcessInfo.processInfo.environment["DK_SETTINGS_BOTTOM"] == "1" {
                        proxy.scrollTo("settings.bottom", anchor: .bottom)
                    }
                    #endif
                }
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("完成") { dismiss() }
                        .foregroundStyle(Theme.accent(for: colorScheme))
                        .accessibilityIdentifier(A11y.Settings.done)
                }
            }
            .confirmationDialog(
                String(localized: "清空后训练记录、计划、档案、我的动作与 API Key 都会删除，无法恢复。"),
                isPresented: $showEraseConfirm,
                titleVisibility: .visible
            ) {
                Button("清空全部数据", role: .destructive, action: eraseAll)
                Button("取消", role: .cancel) {}
            }
            .sheet(isPresented: $showHealthNotice) {
                HealthNoticeView()
            }
            .sheet(isPresented: $showCounters) {
                LocalCountersView()
            }
        }
    }

    private var aboutCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("关于")
                    .font(Typography.rowTitle)
                Spacer()
                Text(versionText)
                    .font(Typography.secondary)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            Text("动刻把 AI 写的计划变成每天按点提醒、逐组执行的日程。数据只存本机，不联网也能用；唯一的网络出口是你自己填的 AI 接口。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            Divider()
            Button {
                showCounters = true
            } label: {
                HStack {
                    Text("本机记录")
                        .font(Typography.rowTitle)
                        .foregroundStyle(Color.primary)
                    Spacer()
                    Image(systemName: Icons.disclosure)
                        .font(Typography.micro)
                        .foregroundStyle(.tertiary)
                }
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(PressableGlassStyle())
            .accessibilityIdentifier(A11y.Settings.countersEntry)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(radius: Theme.Radius.card)
    }

    private var healthCard: some View {
        Button {
            showHealthNotice = true
        } label: {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("健康提示与免责")
                        .font(Typography.rowTitle)
                        .foregroundStyle(Color.primary)
                    Spacer()
                    Image(systemName: Icons.disclosure)
                        .font(Typography.micro)
                        .foregroundStyle(.tertiary)
                }
                Text("计划不替代医生。AI 写的内容可能有错，练前先看一眼。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .multilineTextAlignment(.leading)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableGlassStyle())
        .glassSurface(radius: Theme.Radius.card)
        .accessibilityIdentifier(A11y.Settings.healthNoticeEntry)
    }

    private var dangerCard: some View {
        Button {
            showEraseConfirm = true
        } label: {
            HStack {
                Text(isErasing ? "清空中…" : "清空全部数据")
                    .font(Typography.rowTitle)
                Spacer()
            }
            .foregroundStyle(Theme.danger(for: colorScheme))
            .frame(minHeight: 44)
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableGlassStyle())
        .glassSurface(radius: Theme.Radius.card)
        .disabled(isErasing)
        .id("settings.bottom")
        .accessibilityIdentifier(A11y.Settings.erase)
    }

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(version) (\(build))"
    }

    private func eraseAll() {
        guard isErasing == false else { return }
        isErasing = true
        Task {
            await DataResetService.clearAll(context: modelContext)
            isErasing = false
            dismiss()
            onEraseAll()
        }
    }

    private var reminderCard: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("训练提醒")
                        .font(Typography.rowTitle)
                    Text("按计划在训练日提前提醒")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { settingsStore.settings.enabled },
                    set: { newValue in
                        settingsStore.settings.enabled = newValue
                        onReschedule()
                    }
                ))
                .labelsHidden()
                .tint(Theme.accent(for: colorScheme))
                .accessibilityIdentifier(A11y.Settings.reminderToggle)
            }
            .padding(16)

            Divider().overlay(Color.primary.opacity(0.06)).padding(.leading, 16)

            HStack {
                Text("提前")
                    .font(Typography.rowTitle)
                Spacer()
                Picker("提前", selection: Binding(
                    get: { settingsStore.settings.leadMinutes },
                    set: { newValue in
                        settingsStore.settings.leadMinutes = newValue
                        onReschedule()
                    }
                )) {
                    Text("5 分钟").tag(5)
                    Text("10 分钟").tag(10)
                    Text("15 分钟").tag(15)
                }
                .pickerStyle(.segmented)
                .frame(width: 220)
            }
            .padding(16)
            .opacity(settingsStore.settings.enabled ? 1 : 0.45)
            .disabled(!settingsStore.settings.enabled)

            if let nudge {
                Divider().overlay(Color.primary.opacity(0.06)).padding(.leading, 16)
                nudgeRow(nudge)
            }
        }
        .glassSurface(radius: Theme.Radius.card)
    }

    /// 最近三次这个 weekday 都晚很多才开练，才问一次要不要挪。
    private var nudge: ReminderNudge? {
        guard settingsStore.settings.enabled else { return nil }
        let specs = ReminderPlanBuilder.build(
            plan: plan,
            settings: settingsStore.settings,
            now: Date(),
            language: AppLanguage.current
        )
        let triggers = Dictionary(specs.map { ($0.weekday, $0.triggerTime) }, uniquingKeysWith: { first, _ in first })
        let calendar = Calendar.current
        let samples: [ReminderSample] = sessionStore.sessions
            .sorted { $0.date < $1.date }
            .compactMap { session in
                guard let weekday = Weekday(systemWeekday: calendar.component(.weekday, from: session.date)),
                      let trigger = triggers[weekday] else { return nil }
                let parts = calendar.dateComponents([.hour, .minute], from: session.date)
                guard let hour = parts.hour, let minute = parts.minute else { return nil }
                return ReminderSample(
                    weekday: weekday,
                    reminderMinute: trigger.minutesSinceMidnight,
                    startMinute: hour * 60 + minute
                )
            }
        guard let found = ReminderNudgePlanner.propose(samples: samples) else { return nil }
        return ProposalMemo.shared.hasRejected(fingerprint: found.fingerprint) ? nil : found
    }

    private func nudgeRow(_ nudge: ReminderNudge) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("提醒时间要不要挪")
                .font(Typography.rowTitle)
            Text("最近三次\(nudge.weekday.name(in: AppLanguage.current))，你都在提醒之后 \(nudge.averageLateMinutes) 分钟才开练。挪到 \(nudge.to.stringValue)？计划里的训练时间不动。")
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 10) {
                Button {
                    var settings = settingsStore.settings
                    settings.addShift(nudge.shiftMinutes, for: nudge.weekday)
                    settingsStore.settings = settings
                    onReschedule()
                } label: {
                    Text("挪到 \(nudge.to.stringValue)")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.callToActionInk(for: colorScheme))
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                        .background(Theme.accent(for: colorScheme), in: Capsule())
                }
                .buttonStyle(PressableGlassStyle())
                .accessibilityIdentifier(A11y.Settings.reminderNudgeAccept)

                Button {
                    ProposalMemo.shared.reject(fingerprint: nudge.fingerprint)
                    onReschedule()
                } label: {
                    Text("不用")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .frame(minHeight: 36)
                }
                .buttonStyle(PressableGlassStyle())
                .accessibilityIdentifier(A11y.Settings.reminderNudgeDismiss)
            }
        }
        .padding(16)
    }

    private var largeTextCard: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("大字模式")
                        .font(Typography.rowTitle)
                    Text("字更大、一屏要读的东西更少；系统字号已经更大时按系统的")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Toggle("", isOn: $largeText.isEnabled)
                    .labelsHidden()
                    .tint(Theme.accent(for: colorScheme))
                    .accessibilityIdentifier(A11y.Settings.largeTextToggle)
                    .accessibilityLabel("大字模式")
            }
            .padding(16)
        }
        .glassSurface(radius: Theme.Radius.card)
    }

    private var rackCard: some View {
        Button {
            showRackSheet = true
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("重量档位")
                        .font(Typography.rowTitle)
                        .foregroundStyle(.primary)
                    Text(rack.rack.title)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .padding(16)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableGlassStyle())
        .glassSurface(radius: Theme.Radius.card)
        .accessibilityIdentifier(A11y.Settings.rackRow)
        .sheet(isPresented: $showRackSheet) {
            LoadRackSheet(initial: rack.rack) { rack.save($0) }
        }
    }

    private var deloadCard: some View {
        VStack(spacing: 0) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("减载周")
                        .font(Typography.rowTitle)
                    Text("每 4 周的第 4 周目标降到六成，重量和组数不动；第 5 周自动恢复")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer()
                Toggle("", isOn: deloadWanted)
                    .labelsHidden()
                    .tint(Theme.accent(for: colorScheme))
                    .accessibilityIdentifier(A11y.Settings.deloadToggle)
                    .accessibilityLabel("减载周")
            }
            .padding(16)
        }
        .glassSurface(radius: Theme.Radius.card)
        .paywallGate($deloadGate) { _ in deload.isEnabled = true }
    }

    /// 免费态拨过去只会被弹回原位，所以先判定再改值——关掉永远允许。
    private var deloadWanted: Binding<Bool> {
        Binding(
            get: { deload.isEnabled },
            set: { wanted in
                guard wanted else {
                    deload.isEnabled = false
                    return
                }
                guard deloadGate.admit(.autoDeload, tier: store.tier, usage: usage.snapshot) else { return }
                deload.isEnabled = true
            }
        )
    }

    private var voiceCard: some View {
        VStack(spacing: 0) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    Text("语音提示")
                        .font(Typography.rowTitle)
                    Spacer(minLength: 8)
                    Picker("语音提示", selection: $voice.level) {
                        ForEach(VoiceLevel.allCases, id: \.self) { level in
                            Text(level.label(in: AppLanguage.current)).tag(level)
                        }
                    }
                    .pickerStyle(.segmented)
                    .fixedSize()
                    .accessibilityIdentifier(A11y.Settings.voiceToggle)
                }
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)

            Divider()
                .padding(.leading, 16)

            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(VoiceService.voiceName)
                        .font(Typography.secondary)
                    Text(VoiceService.isEnhancedVoice ? "增强音色" : "默认音色 · 系统设置里可下载更自然的中文语音")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Button {
                    VoiceService.shared.preview()
                } label: {
                    Text("试听")
                        .font(Typography.secondary)
                        .foregroundStyle(Theme.accent(for: colorScheme))
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .disabled(voice.isEnabled == false)
                .opacity(voice.isEnabled ? 1 : 0.4)
                .accessibilityLabel("试听当前音色")
            }
            .padding(16)
        }
        .glassSurface(radius: Theme.Radius.card)
    }

    private var caption: String {
        let detail = voice.level.detail(in: AppLanguage.current)
        guard voice.level.isEnabled else { return detail }
        return String(localized: "\(detail)；静音键打开时不发声")
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("通知权限")
                    .font(Typography.secondary)
                Spacer()
                Text(notifications.statusText)
                    .font(Typography.secondary.weight(.medium))
                    .foregroundStyle(notifications.status == .denied ? Color.red : Theme.accent(for: colorScheme))
            }

            HStack {
                Text("已排程提醒")
                    .font(Typography.secondary)
                Spacer()
                Text("\(notifications.scheduledCount) 条")
                    .font(Typography.secondary.weight(.medium))
                    .monospacedDigit()
                    .accessibilityIdentifier(A11y.Settings.scheduledCount)
            }

            if notifications.status == .notDetermined {
                Button {
                    onRequestAuthorization()
                } label: {
                    Text("开启通知权限")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(PressableGlassStyle())
                .foregroundStyle(Theme.callToActionInk(for: colorScheme))
                .background(
                    Theme.accent(for: colorScheme),
                    in: RoundedRectangle(cornerRadius: Theme.Radius.control, style: .continuous)
                )
                .padding(.top, 4)
            }

            Text("单计划最多 7 条周重复触发器；修改计划后会先清空旧提醒再重排，不会叠加。")
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .glassSurface(radius: Theme.Radius.card)
    }
}
