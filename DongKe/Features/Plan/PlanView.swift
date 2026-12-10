import SwiftUI
import DongKeCore

struct PlanView: View {
    let plan: WorkoutPlan
    /// 第 4 周：目标值已按 0.6 倍显示，页头标一下免得用户以为计划变轻了。
    var isDeloadWeek: Bool = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(PlanStore.self) private var planStore
    @Environment(ProfileStore.self) private var profiles
    @Environment(NotificationService.self) private var notifications
    @Environment(SetLogStore.self) private var setLogStore
    @Environment(SessionStore.self) private var sessionStore
    @State private var showLibrary = false
    @State private var showImport = false
    @State private var showAI = false
    @State private var showAdjust = false
    @State private var selectedDay: PlanDay?
    @State private var proposal: PlanProposal?
    @State private var askedForAdvice = false

    init(plan: WorkoutPlan, isDeloadWeek: Bool = false) {
        self.plan = plan
        self.isDeloadWeek = isDeloadWeek
        #if DEBUG
        let preview = ProcessInfo.processInfo.environment["DK_PREVIEW"] ?? ""
        _showLibrary = State(initialValue: preview == "library" || preview == "detail" || preview == "myexercise")
        _showImport = State(initialValue: preview == "import")
        _showAdjust = State(initialValue: preview == "adjust")
        #endif
    }

    private var planExerciseCount: Int {
        Set(plan.days.flatMap { $0.blocks.flatMap(\.items).map(\.catalogId) }).count
    }

    private var weeks: [(weekday: Weekday, day: PlanDay?)] {
        Weekday.allCases.map { weekday in
            (weekday, plan.days.first(where: { $0.weekday == weekday }))
        }
    }

    private var todayWeekday: Weekday {
        SampleData.weekday(for: Date())
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RadialGradient(
                colors: [Theme.halo(for: colorScheme), .clear],
                center: .init(x: 0.15, y: 0.1),
                startRadius: 0,
                endRadius: 300
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text("计划")
                        .font(Typography.pageTitle)
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .accessibilityIdentifier(A11y.Plan.title)

                    HStack(spacing: 6) {
                        Text(plan.meta.title)
                        if plan.revision > 1 {
                            Text("第 \(plan.revision) 版")
                                .foregroundStyle(.tertiary)
                        }
                        if isDeloadWeek {
                            Text("减载周")
                                .foregroundStyle(Theme.accent(for: colorScheme))
                                .accessibilityIdentifier(A11y.Plan.deloadBadge)
                        }
                    }
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.top, 2)

                    VStack(spacing: 0) {
                        ForEach(Array(weeks.enumerated()), id: \.offset) { index, entry in
                            row(entry.weekday, entry.day)
                            if index < weeks.count - 1 {
                                Divider()
                                    .overlay(Color.primary.opacity(0.06))
                                    .padding(.leading, 16)
                            }
                        }
                    }
                    .padding(.vertical, 4)
                    .glassSurface(radius: Theme.Radius.glassCard)
                    .padding(.horizontal, 16)
                    .padding(.top, 20)

                    HStack(spacing: 6) {
                        Text("每周 \(plan.meta.daysPerWeek) 天 · 每次 \(plan.meta.sessionMinutes) 分钟 · \(planExerciseCount) 个动作")
                        PlanOriginBadge(source: plan.source)
                    }
                    .font(Typography.meta)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 16)
                    .padding(.top, 10)

                    if let proposal {
                        DoseProposalCard(proposal: proposal, onAccept: accept, onReject: reject)
                            .padding(.horizontal, 16)
                            .padding(.top, 14)
                    } else if plan.source.isMachineWritten {
                        Button {
                            askedForAdvice = true
                            refreshProposal()
                        } label: {
                            Text("看看这份计划可以怎么调")
                                .font(Typography.meta)
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(12)
                                .background(
                                    Color.primary.opacity(0.05),
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous)
                                )
                        }
                        .buttonStyle(PressableGlassStyle())
                        .padding(.horizontal, 16)
                        .padding(.top, 14)
                    }

                    aiEntry
                        .padding(.horizontal, 16)
                        .padding(.top, 14)

                    HStack(spacing: 10) {
                        entryButton(title: String(localized: "动作库"), symbol: Icons.library) {
                            showLibrary = true
                        }
                        entryButton(title: String(localized: "导入计划"), symbol: Icons.importPlan) {
                            showImport = true
                        }
                        .accessibilityIdentifier(A11y.Plan.importPlan)
                        entryButton(title: AppLanguage.text("调整", "Adjust"), symbol: Icons.edit) {
                            showAdjust = true
                        }
                        .accessibilityIdentifier(A11y.Plan.adjustEntry)
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 14)

                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .contentMargins(.bottom, 96, for: .scrollContent)
        }
        .sheet(isPresented: $showLibrary) {
            ExerciseLibraryView { showLibrary = false }
        }
        .sheet(item: $selectedDay) { day in
            PlanDayDetailView(day: day)
        }
        .sheet(isPresented: $showAI) {
            QuickAIPlanSheet { saved in
                planStore.save(saved)
                showAI = false
                Task {
                    if notifications.status == .authorized || notifications.status == .provisional {
                        await notifications.reschedule(
                            plan: saved,
                            settings: ReminderSettingsStore.shared.settings
                        )
                    }
                }
            }
        }
        .sheet(isPresented: $showImport) {
            ImportView { imported in
                planStore.save(imported)
                showImport = false
                Task {
                    if notifications.status == .authorized || notifications.status == .provisional {
                        await notifications.reschedule(
                            plan: imported,
                            settings: ReminderSettingsStore.shared.settings
                        )
                    }
                }
            }
        }
        .sheet(isPresented: $showAdjust) {
            PlanAdjustView(plan: plan, profile: profiles.profile ?? UserProfile()) { newProfile, newPlan in
                profiles.save(newProfile)
                planStore.save(newPlan)
                showAdjust = false
                Task {
                    if notifications.status == .authorized || notifications.status == .provisional {
                        await notifications.reschedule(
                            plan: newPlan,
                            settings: ReminderSettingsStore.shared.settings
                        )
                    }
                }
            }
        }
        .task(id: plan.revision) {
            refreshProposal()
        }
    }

    private func refreshProposal() {
        let memo = ProposalMemo.shared
        memo.settle(with: setLogStore.recentLogs())
        if let baseline = memo.rebuildBaseline, lastSessionHeldUp() {
            proposal = DoseAdjustment.restoreProposal(from: baseline, current: plan)
            return
        }
        let context = DoseContext(
            plan: plan,
            logs: setLogStore.recentLogs(),
            memory: ProposalMemo.shared.memory,
            sessionStarts: sessionStore.sessions.map(\.date),
            asked: askedForAdvice,
            rack: LoadRackStore.shared.rack,
            language: AppLanguage.current
        )
        guard let found = DoseAdjustment.propose(context) else {
            proposal = nil
            return
        }
        proposal = found
    }

    private func lastSessionHeldUp() -> Bool {
        guard let last = sessionStore.sessions.first, last.plannedSets > 0 else { return false }
        return Double(last.completedSets) / Double(last.plannedSets) >= 0.8
    }

    private func accept() {
        guard let proposal else { return }
        if proposal.kind == .rebuild {
            ProposalMemo.shared.rememberBaseline(plan)
        }
        if ProposalMemo.shared.rebuildBaseline != nil, proposal.kind == .dose {
            ProposalMemo.shared.clearBaseline()
        }
        let next = DoseAdjustment.apply(proposal, to: plan)
        planStore.save(next)
        ProposalMemo.shared.accept(proposal)
        self.proposal = nil
        Task {
            if notifications.status == .authorized || notifications.status == .provisional {
                await notifications.reschedule(
                    plan: next,
                    settings: ReminderSettingsStore.shared.settings
                )
            }
        }
    }

    private func reject() {
        guard let proposal else { return }
        ProposalMemo.shared.reject(proposal)
        self.proposal = nil
    }

    private var aiEntry: some View {
        Button {
            showAI = true
        } label: {
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("说一句，让 AI 排计划")
                        .font(Typography.rowTitle)
                        .foregroundStyle(.primary)
                    Text("例如：最近肩颈不适，每周三次，每次 30 分钟，有哑铃")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 8)
                Image(systemName: Icons.disclosure)
                    .font(Typography.capsLabel)
                    .foregroundStyle(.tertiary)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressableGlassStyle())
        .glassSurface(radius: Theme.Radius.card)
        .accessibilityIdentifier(A11y.Plan.aiEntry)
    }

    private func entryButton(title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol)
                    .font(Typography.secondary.weight(.medium))
                Text(title)
                    .font(Typography.secondary.weight(.medium))
            }
            .foregroundStyle(Theme.accent(for: colorScheme))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
        }
        .buttonStyle(PressableGlassStyle())
        .glassSurface(radius: Theme.Radius.card)
    }

    /// 「20:30 · 约 35 分钟」：时间本身两种语言一样，只有后半句要翻。
    private static func timeLine(_ time: TimeOfDay, minutes: Int) -> String {
        let clock = String(format: "%02d:%02d", time.hour, time.minute)
        return String(localized: "\(clock) · 约 \(minutes) 分钟")
    }

    private func row(_ weekday: Weekday, _ day: PlanDay?) -> some View {
        let isToday = weekday == todayWeekday
        let isTraining = !(day?.isRestDay ?? true)
        return Button {
            selectedDay = day
        } label: {
            HStack(spacing: 12) {
                Text(weekday.shortName(in: AppLanguage.current))
                    .font(Typography.secondary.weight(isToday ? .semibold : .regular))
                    .foregroundStyle(isToday ? Theme.accent(for: colorScheme) : .secondary)
                    .frame(minWidth: 44, alignment: .leading)
                    .fixedSize(horizontal: true, vertical: false)

                Circle()
                    .fill(isTraining ? Theme.accent(for: colorScheme) : Color.primary.opacity(0.15))
                    .frame(width: 6, height: 6)

                VStack(alignment: .leading, spacing: 1) {
                    Text(day?.title ?? String(localized: "休息"))
                        .font(Typography.rowTitle.weight(isTraining ? .medium : .regular))
                        .foregroundStyle(isTraining ? .primary : .secondary)
                        .fixedSize(horizontal: false, vertical: true)
                    if let time = day?.scheduledTime, isTraining {
                        Text(Self.timeLine(time, minutes: day?.estimatedMinutes ?? 0))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .layoutPriority(1)

                Spacer(minLength: 8)

                if isToday {
                    Text("今天")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.accent(for: colorScheme))
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.halo(for: colorScheme), in: Capsule())
                }

                if day != nil {
                    Image(systemName: Icons.disclosure)
                        .font(Typography.capsLabel)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 11)
        }
        .buttonStyle(PressableGlassStyle())
        .disabled(day == nil)
        .accessibilityIdentifier("\(A11y.Plan.dayRow).\(weekday.rawValue)")
        .accessibilityHint(day?.isRestDay == true ? String(localized: "休息日") : String(localized: "查看当天动作"))
    }
}
