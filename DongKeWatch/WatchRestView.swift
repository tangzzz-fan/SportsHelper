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
        let remaining = max(0, session.remainingSeconds)
        return String(format: "%02d:%02d", remaining / 60, remaining % 60)
    }

    private var spokenRemaining: String {
        let seconds = max(0, session.remainingSeconds) / 10 * 10
        let minutes = seconds / 60
        let rest = seconds % 60
        if minutes > 0, rest > 0 { return "\(minutes) 分 \(rest) 秒" }
        if minutes > 0 { return "\(minutes) 分" }
        return "\(rest) 秒"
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
            let lineWidth = max(6, min(geometry.size.width, geometry.size.height) * 0.045)
            // 直径要减掉两倍线宽：环是沿半径外侧描边的，不减就会被屏幕左右各切掉半条线。
            let side = min(geometry.size.width, geometry.size.height) - lineWidth * 2
            let digitSize = min(64, side * 0.34)

            ZStack {
                Circle()
                    .stroke(ringColor.opacity(0.16), lineWidth: lineWidth)

                Circle()
                    .trim(from: 0, to: session.restProgress)
                    .stroke(
                        ringColor,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.25), value: session.restProgress)

                VStack(spacing: 0) {
                    if let summary = setSummary {
                        // 分两行：环在 12 点方向的可用弦宽只有约 0.6 个直径，
                        // 「俯卧撑 · 第 1 组，共 3 组」一行放不下，会压到弧上。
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
                        Button("完成本组") {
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
            AccessibilityNotification.Announcement("休息剩余 \(value)").post()
        }
    }
}

/// 不透明胶囊：环从这里穿过去会被盖住，按钮的文字才读得清。
private struct RestRingButtonStyle: ButtonStyle {
    let tint: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(minHeight: 30)
            .background(Capsule().fill(Color.black))
            .overlay(
                Capsule().strokeBorder(
                    tint.opacity(configuration.isPressed ? 0.7 : 0.35),
                    lineWidth: 1
                )
            )
            .contentShape(Capsule())
    }
}
