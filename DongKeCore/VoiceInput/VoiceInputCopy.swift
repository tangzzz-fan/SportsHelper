import Foundation

/// 语音输入的全部界面文案。
///
/// 这些字会直接进 `Text(...)`，Core 里没有 catalog 兜底，漏传语言就是英文界面上的
/// 中文（2026-12-10 走查抓到）。正文用 `localized(_:_:)` 取，无参静态属性保留
/// 中文原文，既有测试与中文路径不用改。
public enum VoiceInputCopy {
    public enum Key: Sendable {
        case actionStart
        case actionStop
        case actionCancel
        case openSettings
        case capHint
        case privacy
        case listeningHint
        case onlineTitle
        case onlineBody
        case onlineAccept
        case onlineDecline
        case permissionTitle
        case permissionBody
        case settingsHint
    }

    public static func localized(_ key: Key, _ language: CoreLanguage) -> String {
        switch key {
        case .actionStart:
            language.pick(zh: "说一句", en: "Speak")
        case .actionStop:
            language.pick(zh: "停，用这段", en: "Stop and use this")
        case .actionCancel:
            language.pick(zh: "取消", en: "Cancel")
        case .openSettings:
            language.pick(zh: "去设置", en: "Open Settings")
        case .capHint:
            language.pick(
                zh: "最多 \(Int(VoiceInputLimit.maxDuration)) 秒，\(VoiceInputLimit.maxCharacters) 字以内",
                en: "Up to \(Int(VoiceInputLimit.maxDuration))s, \(VoiceInputLimit.maxCharacters) characters"
            )
        case .privacy:
            language.pick(
                zh: "不保存录音，只把识别出的文字填进输入框。",
                en: "Audio isn’t saved — only the recognised text goes into the field."
            )
        case .listeningHint:
            language.pick(
                zh: "正在听…说完点「停，用这段」",
                en: "Listening… tap “Stop and use this” when you’re done"
            )
        case .onlineTitle:
            language.pick(
                zh: "这台设备没有离线中文识别",
                en: "This device has no offline English model"
            )
        case .onlineBody:
            language.pick(
                zh: "继续会用 Apple 的语音服务转写：录音由 Apple 处理，本 App 不保存音频，只留文字。也可以改用键盘输入。",
                en: "Continuing uses Apple’s speech service: Apple handles the audio, this app keeps only the text. You can type instead."
            )
        case .onlineAccept:
            language.pick(zh: "允许联网识别", en: "Allow online recognition")
        case .onlineDecline:
            language.pick(zh: "改用键盘", en: "Type instead")
        case .permissionTitle:
            language.pick(zh: "用语音说一句", en: "Say it out loud")
        case .permissionBody:
            language.pick(
                zh: "需要「语音识别」和「麦克风」两项权限。录音只在本机转成文字，不会上传到我们的服务器。",
                en: "Needs speech recognition and microphone access. Audio is transcribed on this device and never uploaded to us."
            )
        case .settingsHint:
            language.pick(
                zh: "在「设置 → 动刻」里可以打开这两项权限。",
                en: "You can enable both in Settings → DongKe."
            )
        }
    }

    public static let actionStart = localized(.actionStart, .zhHans)
    public static let actionStop = localized(.actionStop, .zhHans)
    public static let actionCancel = localized(.actionCancel, .zhHans)
    public static let openSettings = localized(.openSettings, .zhHans)
    public static let capHint = localized(.capHint, .zhHans)
    public static let privacy = localized(.privacy, .zhHans)
    public static let listeningHint = localized(.listeningHint, .zhHans)
    public static let onlineTitle = localized(.onlineTitle, .zhHans)
    public static let onlineBody = localized(.onlineBody, .zhHans)
    public static let onlineAccept = localized(.onlineAccept, .zhHans)
    public static let onlineDecline = localized(.onlineDecline, .zhHans)
    public static let permissionTitle = localized(.permissionTitle, .zhHans)
    public static let permissionBody = localized(.permissionBody, .zhHans)
    public static let settingsHint = localized(.settingsHint, .zhHans)
}
