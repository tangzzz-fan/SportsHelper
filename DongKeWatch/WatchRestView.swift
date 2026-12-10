import SwiftUI
import DongKeCore

/// 组间休息页：环贴着屏幕边缘，秒数在环内，两个按钮压在环底部。
///
/// 为什么环占满整屏、而不是在上面留一块独立区域：抬腕一眼要先读到秒数，
/// 环只负责给余光一个「还剩多少」的印象。把环缩小会把数字一起压小，
/// 那是本末倒置。按钮因此需要一层不透明底，把环在底部断开。
struct WatchRestView: View {
    @Bindable var session: WatchWorkoutSession
    let context: WatchContext

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    private var timeText: String {
        WatchRingFormat.timeText(remaining: session.remainingSeconds)
    }

    private var spokenRemaining: String {
        WatchRingFormat.spoken(remaining: session.remainingSeconds)
    }

    private var setSummary: (name: String, setIndex: Int, setCount: Int)? {
        guard let steps = context.checkpoint.steps,
              steps.indices.contains(context.checkpoint.stepIndex)
        else {
            return nil
        }
        for index in context.checkpoint.stepIndex..<steps.count {
            if case let .set(prescriptionId, setIndex, _, _) = steps[index],
               let exercise = context.exercise(for: prescriptionId) {
                return (exercise.name, setIndex, exercise.setCount)
            }
        }
        return nil
    }

    private var ringColor: Color {
        session.isFinalStretch ? WatchTheme.warning : WatchTheme.accent
    }

    var body: some View {
        GeometryReader { geometry in
            let lineWidth = WatchRingMetrics.lineWidth(for: geometry.size)
            let side = WatchRingMetrics.side(for: geometry.size, lineWidth: lineWidth)
            let digitSize = WatchRingMetrics.digitSize(for: side)

            ZStack {
                WatchRing(progress: session.restProgress, tint: ringColor, lineWidth: lineWidth)

                VStack(spacing: 0) {
                    if let summary = setSummary {
                        // 分两行：环在 12 点方向的可用弦宽只有约 0.6 个直径，
                        // 「俯卧撑 · 第 1 组，共 3 组」一行放不下，会压到弧上。
                        // 动作名本身只给一行：英文长名折两行会横穿弧线（2026-12-10 实测）。
                        VStack(spacing: 1) {
                            Text(summary.name)
                                .font(.system(size: 13, weight: .medium))
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                            Text("第 \(summary.setIndex) 组，共 \(summary.setCount) 组")
                                .font(.system(size: 11))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                        }
                        .padding(.top, side * 0.08)
                    }

                    Spacer(minLength: 0)

                    Text(timeText)
                        .font(.system(size: digitSize, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(session.isFinalStretch ? WatchTheme.warning : .primary)
                        .accessibilityLabel("休息剩余")
                        .accessibilityValue(spokenRemaining)

                    Spacer(minLength: 0)

                    HStack(spacing: 6) {
                        Button("+15 秒") {
                            session.extend(by: 15)
                        }
                        .lineLimit(1)
                        .fixedSize()
                        // 「完成」而不是「完成本组」：42mm 上要和「+15 秒」并排，
                        // 两个按钮一起超宽会把左右两端裁掉。
                        Button("完成") {
                            session.finishRest()
                        }
                        .lineLimit(1)
                        .fixedSize()
                    }
                    .font(.footnote)
                    .buttonStyle(RestRingButtonStyle(tint: ringColor))
                    .padding(.bottom, side * 0.05)
                }
                .frame(width: side * 0.9)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .onChange(of: spokenRemaining) { _, value in
            guard voiceOverEnabled, session.isResting else { return }
            AccessibilityNotification.Announcement(String(localized: "休息剩余 \(value)")).post()
        }
    }
}

/// 不透明胶囊：环从这里穿过去会被盖住，按钮的文字才读得清。
private struct RestRingButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(WatchCapsule(tint: tint, emphasized: configuration.isPressed))
    }
}
