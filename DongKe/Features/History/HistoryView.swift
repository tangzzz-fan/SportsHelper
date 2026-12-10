import Charts
import SwiftUI
import DongKeCore

struct HistoryView: View {
    var weeklyTarget: Int = 3

    @Environment(SessionStore.self) private var store
    @Environment(SetLogStore.self) private var setLogStore
    @Environment(PlanStore.self) private var planStore
    @Environment(\.colorScheme) private var colorScheme

    @State private var report = DoseReport()
    @State private var highlights = WeekHighlights()
    @State private var calibration = PredictionCalibration(unit: .reps, weeks: [])
    @State private var acceptedThisWeek = 0
    @State private var showReceipt = false

    private var receiptText: String {
        guard let plan = planStore.plan else { return "" }
        return TrainingReceiptBuilder.build(
            logs: setLogStore.recentLogs(limit: 600),
            plan: plan
        ).text
    }

    private var formatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: AppLanguage.isEnglish ? "en_US" : "zh_CN")
        formatter.setLocalizedDateFormatFromTemplate("MMMd")
        return formatter
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RadialGradient(
                colors: [Theme.halo(for: colorScheme), .clear],
                center: .init(x: 0.85, y: 0.08),
                startRadius: 0,
                endRadius: 280
            )
            .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("记录")
                            .font(Typography.pageTitle)
                        Spacer()
                        if planStore.plan != nil {
                            Button("复制回执") { showReceipt = true }
                                .font(Typography.secondary)
                                .foregroundStyle(Theme.accent(for: colorScheme))
                                .accessibilityIdentifier(A11y.Summary.copyReceipt)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 8)

                    doseCard
                        .padding(.horizontal, 16)
                        .padding(.top, 16)

                    if report.muscles.isEmpty == false {
                        muscleCard
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                    }

                    if report.isEmpty == false {
                        trendCard
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                    }

                    if report.skips.isEmpty == false {
                        skipCard
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                    }

                    if calibration.isPublishable {
                        calibrationCard
                            .padding(.horizontal, 16)
                            .padding(.top, 12)
                    }

                    Text("最近训练")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 16)
                        .padding(.top, 20)
                        .padding(.bottom, 8)

                    if store.sessions.isEmpty {
                        emptyCard
                    } else {
                        sessionCard
                    }
                }
            }
            .scrollBounceBehavior(.basedOnSize)
            .contentMargins(.bottom, 96, for: .scrollContent)
        }
        .sheet(isPresented: $showReceipt) {
            ReceiptSheet(text: receiptText)
        }
        .task(id: store.sessions.count) {
            reload()
        }
    }

    private func reload() {
        let logs = setLogStore.recentLogs()
        report = DoseReportBuilder.build(logs: logs)
        highlights = WeekHighlightsBuilder.build(logs: logs)
        calibration = PredictionCalibrationBuilder.build(logs: logs)
        let start = HistoryStats.weekStart(for: Date(), calendar: Calendar(identifier: .gregorian))
        let days = Set(ProposalMemo.shared.memory.acceptedChanges
            .filter { $0.at >= start }
            .map { Calendar.current.startOfDay(for: $0.at) })
        acceptedThisWeek = days.count
    }

    private var doseCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .firstTextBaseline, spacing: 24) {
                metric(value: "\(report.effectiveSets)", label: String(localized: "本周有效组"))
                metric(value: "\(store.completedDaysThisWeek) / \(weeklyTarget)", label: String(localized: "训练天"))
                metric(value: AppLanguage.streakDays(store.streakDays), label: String(localized: "连续"))
                Spacer()
            }

            if let headline = highlights.headline(in: AppLanguage.current) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(headline)
                        .font(Typography.secondary.weight(.semibold))
                        .foregroundStyle(Theme.accent(for: colorScheme))
                    if let names = highlights.names(in: AppLanguage.current) {
                        Text(names)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .accessibilityIdentifier(A11y.History.weekRecords)
            }

            Text(footnote)
                .font(.caption)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(radius: Theme.Radius.glassCard)
    }

    private var footnote: String {
        guard report.isEmpty == false else {
            return String(localized: "练完一组记下来，这里会告诉你这一周每块肌肉练了几组。")
        }
        var parts = [String(localized: "完成 \(report.completedSets) 组")]
        if report.extraSets > 0 {
            parts.append(String(localized: "额外 \(report.extraSets) 组"))
        }
        if report.skippedSets > 0 {
            parts.append(String(localized: "跳过 \(report.skippedSets) 组"))
        }
        if acceptedThisWeek > 0 {
            parts.append(String(localized: "计划改过 \(acceptedThisWeek) 次"))
        }
        return parts.joined(separator: " · ")
    }

    private var muscleCard: some View {
        let peak = max(1, report.muscles.map(\.sets).max() ?? 1)
        return VStack(alignment: .leading, spacing: 10) {
            Text("这周练到哪儿")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            ForEach(report.muscles) { dose in
                muscleRow(dose, peak: peak)
            }

            if report.unassignedSets > 0 {
                Text("另有 \(report.unassignedSets) 组没有动作归属（旧版本记录），没算进上面的分布。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(radius: Theme.Radius.glassCard)
    }

    private func muscleRow(_ dose: DoseReport.MuscleDose, peak: Int) -> some View {
        HStack(spacing: 10) {
            Text(dose.muscle.name(in: AppLanguage.current).capitalizedFirst)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 44, alignment: .leading)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.primary.opacity(0.08))
                    Capsule()
                        .fill(Theme.accent(for: colorScheme))
                        .frame(width: max(4, proxy.size.width * Double(dose.sets) / Double(peak)))
                }
            }
            .frame(height: 8)

            Text("\(dose.sets)")
                .font(Typography.secondary.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(dose.sets == 0 ? Color.secondary : Color.primary)
                .frame(width: 22, alignment: .trailing)

            Text(deltaText(dose))
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 36, alignment: .trailing)
        }
    }

    private func deltaText(_ dose: DoseReport.MuscleDose) -> String {
        if dose.previous == 0 {
            return dose.sets > 0 ? String(localized: "新") : "—"
        }
        if dose.delta == 0 { return String(localized: "持平") }
        return dose.delta > 0 ? "↑\(dose.delta)" : "↓\(-dose.delta)"
    }

    private var trendCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("四周有效组")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            Chart {
                ForEach(Array(report.weeklySets.enumerated()), id: \.offset) { index, value in
                    BarMark(
                        x: .value(String(localized: "周"), weekLabel(index)),
                        y: .value(String(localized: "有效组"), value)
                    )
                    .foregroundStyle(
                        index == report.weeklySets.count - 1
                            ? Theme.accent(for: colorScheme)
                            : Color.primary.opacity(0.18)
                    )
                    .cornerRadius(3)
                }
            }
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.caption2)
                        .foregroundStyle(Color.secondary)
                }
            }
            .frame(height: 68)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(radius: Theme.Radius.glassCard)
    }

    private func weekLabel(_ index: Int) -> String {
        let remaining = report.weeklySets.count - 1 - index
        return AppLanguage.weeksAgo(remaining)
    }

    private var calibrationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("我的猜测有多准")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            Chart {
                ForEach(Array(calibration.weeks.enumerated()), id: \.element.id) { index, week in
                    BarMark(
                        x: .value(String(localized: "周"), calibrationLabel(index)),
                        y: .value(String(localized: "平均差"), week.meanAbsoluteError)
                    )
                    .foregroundStyle(
                        index == calibration.weeks.count - 1
                            ? Theme.accent(for: colorScheme)
                            : Color.primary.opacity(0.18)
                    )
                    .cornerRadius(3)
                }
            }
            .chartYAxis(.hidden)
            .chartLegend(.hidden)
            .chartXAxis {
                AxisMarks { _ in
                    AxisValueLabel()
                        .font(.caption2)
                        .foregroundStyle(Color.secondary)
                }
            }
            .frame(height: 68)

            if let headline = calibration.headline(in: AppLanguage.current) {
                Text(headline)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(radius: Theme.Radius.glassCard)
        .accessibilityIdentifier(A11y.History.calibration)
    }

    private func calibrationLabel(_ index: Int) -> String {
        let calendar = Calendar(identifier: .gregorian)
        let current = HistoryStats.weekStart(for: Date(), calendar: calendar)
        let start = calibration.weeks[index].start
        let gap = calendar.dateComponents([.weekOfYear], from: start, to: current).weekOfYear ?? 0
        return AppLanguage.weeksAgo(gap)
    }

    private var skipCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("为什么没做")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)

            HStack(spacing: 8) {
                ForEach(report.skips) { slice in
                    Text("\(slice.reason.name(in: AppLanguage.current)) \(slice.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.primary.opacity(0.06), in: Capsule())
                }
                Spacer(minLength: 0)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(radius: Theme.Radius.glassCard)
    }

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("还没有训练记录")
                .font(Typography.rowTitle)
            Text("完成一次训练后，这里会出现这周的剂量、四周走势和最近几次。")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassSurface(radius: Theme.Radius.glassCard)
        .padding(.horizontal, 16)
    }

    private var sessionCard: some View {
        VStack(spacing: 0) {
            ForEach(Array(store.sessions.enumerated()), id: \.element.id) { index, item in
                historyRow(item)
                if index < store.sessions.count - 1 {
                    Divider()
                        .overlay(Color.primary.opacity(0.06))
                        .padding(.leading, 16)
                }
            }
        }
        .glassSurface(radius: Theme.Radius.glassCard)
        .padding(.horizontal, 16)
    }

    private func metric(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(Typography.detailTitle)
                .monospacedDigit()
            Text(label)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }

    private func historyRow(_ item: SessionSummary) -> some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(item.title)
                        .font(Typography.rowTitle)
                        .fixedSize(horizontal: false, vertical: true)
                    if item.origin == .watch {
                        Text("手表")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(.secondary)
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .background(Color.primary.opacity(0.07), in: Capsule())
                    }
                }
                Text(formatter.string(from: item.date))
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .layoutPriority(1)

            Spacer(minLength: 8)

            Text("\(Int((item.completionRate * 100).rounded()))%")
                .font(Typography.secondary.weight(.semibold))
                .monospacedDigit()
                .fixedSize(horizontal: true, vertical: false)
                .foregroundStyle(item.completionRate >= 1 ? Theme.accent(for: colorScheme) : .primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}
