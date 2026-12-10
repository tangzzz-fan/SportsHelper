import Foundation

public enum VoiceInputFailure: String, Equatable, Sendable, CaseIterable {
    case speechDenied
    case microphoneDenied
    case restricted
    case noRecognizer
    case onDeviceUnavailable
    case noSpeech
    case interrupted

    public var message: String { message(in: .zhHans) }

    public func message(in language: CoreLanguage) -> String {
        switch self {
        case .speechDenied:
            return language.pick(
                zh: "「语音识别」权限关着，说不了。去设置里打开它，或者直接用键盘输入。",
                en: "Speech Recognition is off, so I can’t listen. Turn it on in Settings, or just type."
            )
        case .microphoneDenied:
            return language.pick(
                zh: "「麦克风」权限关着，听不到你说话。去设置里打开它，键盘输入随时可用。",
                en: "Microphone access is off, so I can’t hear you. Turn it on in Settings, or type instead."
            )
        case .restricted:
            return language.pick(
                zh: "这台设备暂时不允许语音识别，先用键盘输入吧。",
                en: "Speech recognition isn’t allowed on this device right now. Please type instead."
            )
        case .noRecognizer:
            return language.pick(
                zh: "中文语音识别现在不可用，先用键盘输入吧。",
                en: "Speech recognition isn’t available right now. Please type instead."
            )
        case .onDeviceUnavailable:
            return language.pick(
                zh: "这台设备没有中文离线语音包。可以允许联网识别，或者直接打字。",
                en: "This device has no offline speech model. Allow online recognition, or just type."
            )
        case .noSpeech:
            return language.pick(
                zh: "没听到说话。再点一次，或者直接打字。",
                en: "I didn’t hear anything. Try again, or just type."
            )
        case .interrupted:
            return language.pick(
                zh: "录音中断了，再点一次试试。",
                en: "Recording was interrupted. Give it another try."
            )
        }
    }

    public var opensSettings: Bool {
        switch self {
        case .speechDenied, .microphoneDenied, .restricted:
            return true
        case .noRecognizer, .onDeviceUnavailable, .noSpeech, .interrupted:
            return false
        }
    }
}

public enum VoiceInputPhase: Equatable, Sendable {
    case idle
    case requestingAuthorization
    case awaitingOnlineConsent
    case listening
    case finished(String)
    case failed(VoiceInputFailure)

    public var isBusy: Bool {
        switch self {
        case .requestingAuthorization, .awaitingOnlineConsent, .listening:
            return true
        case .idle, .finished, .failed:
            return false
        }
    }

    public var isListening: Bool {
        self == .listening
    }

    public var failure: VoiceInputFailure? {
        if case .failed(let reason) = self { return reason }
        return nil
    }
}
