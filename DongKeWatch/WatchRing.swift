import SwiftUI

/// 环形进度的几何。休息页和微剂量镜像共用一套：
/// 直径要减掉两倍线宽，否则环会被屏幕左右各切掉半条线。
enum WatchRingMetrics {
    static func lineWidth(for size: CGSize) -> CGFloat {
        max(6, min(size.width, size.height) * 0.045)
    }

    static func side(for size: CGSize, lineWidth: CGFloat) -> CGFloat {
        min(size.width, size.height) - lineWidth * 2
    }

    static func digitSize(for side: CGFloat) -> CGFloat {
        min(64, side * 0.34)
    }
}

/// 环内那几个字怎么排、怎么念。两个页面本来各写一份，改了字体只改一处才对。
enum WatchRingFormat {
    static func timeText(remaining: Int) -> String {
        let seconds = max(0, remaining)
        return String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    /// 播报按 10 秒取整：读「剩余 1 分 30 秒」比读秒有用。
    static func spoken(remaining: Int) -> String {
        let seconds = max(0, remaining) / 10 * 10
        let minutes = seconds / 60
        let rest = seconds % 60
        if minutes > 0, rest > 0 { return String(localized: "\(minutes) 分 \(rest) 秒") }
        if minutes > 0 { return String(localized: "\(minutes) 分") }
        return String(localized: "\(rest) 秒")
    }
}

/// 轨道 + 进度弧。弧从 12 点方向顺时针，长度 = 剩余 / 整段。
struct WatchRing: View {
    let progress: Double
    let tint: Color
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(tint.opacity(0.16), lineWidth: lineWidth)

            Circle()
                .trim(from: 0, to: min(1, max(0, progress)))
                .stroke(tint, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.25), value: progress)
        }
    }
}

/// 环底部的黑底胶囊：环从这儿穿过去会被盖住，文字才读得清。
struct WatchCapsule: ViewModifier {
    let tint: Color
    var emphasized: Bool = false

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .frame(minHeight: 30)
            .background(Capsule().fill(Color.black))
            .overlay(
                Capsule().strokeBorder(tint.opacity(emphasized ? 0.7 : 0.35), lineWidth: 1)
            )
            .contentShape(Capsule())
    }
}
