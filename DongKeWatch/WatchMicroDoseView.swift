import SwiftUI
import DongKeCore

/// 微剂量在手表上的只读镜像。
///
/// 这里没有任何按钮：计时以 iPhone 为准，两边各自推进一定会分叉
/// （手机点「做完这组」时手表还在等，反之亦然）。用户抬腕只需要看还剩多少。
struct WatchMicroDoseView: View {
    let mirror: MicroDoseMirror
    let now: Date

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOverEnabled

    private var remaining: Int {
        max(0, Int(mirror.endAt.timeIntervalSince(now).rounded(.up)))
    }

    private var timeText: String {
        WatchRingFormat.timeText(remaining: remaining)
    }

    /// 分母是这一小段的总时长（做 40 秒 / 组间 20 秒），不是整节三分钟。
    private var progress: Double {
        guard mirror.totalSeconds > 0 else { return 0 }
        return min(1, max(0, mirror.endAt.timeIntervalSince(now) / Double(mirror.totalSeconds)))
    }

    private var isFinalStretch: Bool { remaining <= 10 }

    private var ringColor: Color {
        isFinalStretch ? WatchTheme.warning : WatchTheme.accent
    }

    private var spokenRemaining: String {
        WatchRingFormat.spoken(remaining: remaining)
    }

    var body: some View {
        GeometryReader { geometry in
            let lineWidth = WatchRingMetrics.lineWidth(for: geometry.size)
            let side = WatchRingMetrics.side(for: geometry.size, lineWidth: lineWidth)
            let digitSize = WatchRingMetrics.digitSize(for: side)

            ZStack {
                WatchRing(progress: progress, tint: ringColor, lineWidth: lineWidth)

                VStack(spacing: 0) {
                    // 环在 12 点方向的弦宽只有约 0.6 个直径，两行放得下，一行会压到弧上。
                    // 动作名因此只给一行：英文长名折两行的第一行会横穿弧线。
                    VStack(spacing: 1) {
                        Text(mirror.name)
                            .font(.system(size: 13, weight: .medium))
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text("第 \(mirror.setIndex) 组，共 \(mirror.setCount) 组")
                            .font(.system(size: 11))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(.top, side * 0.08)

                    Spacer(minLength: 0)

                    Text(timeText)
                        .font(.system(size: digitSize, weight: .light, design: .rounded))
                        .monospacedDigit()
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .foregroundStyle(isFinalStretch ? WatchTheme.warning : .primary)

                    Spacer(minLength: 0)

                    Text(mirror.isResting ? String(localized: "组间休息") : String(localized: "做 \(mirror.totalSeconds) 秒"))
                        .font(.footnote)
                        .modifier(WatchCapsule(tint: ringColor))
                        .padding(.bottom, side * 0.05)
                }
                .frame(width: side * 0.9)
            }
            .frame(width: side, height: side)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            String(localized: "\(mirror.name)，第 \(mirror.setIndex) 组，共 \(mirror.setCount) 组，")
                + (mirror.isResting ? String(localized: "组间休息") : String(localized: "活动"))
        )
        .accessibilityValue(String(localized: "剩余 \(spokenRemaining)"))
        .onChange(of: spokenRemaining) { _, value in
            guard voiceOverEnabled else { return }
            AccessibilityNotification.Announcement(String(localized: "剩余 \(value)")).post()
        }
    }
}
