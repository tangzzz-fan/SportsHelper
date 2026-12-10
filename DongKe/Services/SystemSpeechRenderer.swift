import AVFoundation
import DongKeCore
import os

private let voiceLog = Logger(subsystem: "app.dongke.ios", category: "voice")

enum VoicePicker {
    struct Choice {
        let voice: AVSpeechSynthesisVoice?
        let name: String
        let isEnhanced: Bool
    }

    private static let cached = pick(language: "zh-CN")

    static func best(for language: CoreLanguage) -> Choice {
        // 中英各缓存一份：切语言不需要重启，但每次朗读都筛一遍音色太贵。
        language == .en ? cachedEnglish : cached
    }

    private static let cachedEnglish = pick(language: "en-US")

    private static func pick(language code: String) -> Choice {
        let candidates = AVSpeechSynthesisVoice.speechVoices().filter {
            $0.language == code && $0.voiceTraits.contains(.isNoveltyVoice) == false
        }
        if let best = candidates.max(by: { $0.quality.rawValue < $1.quality.rawValue }) {
            let names = candidates.map { "\($0.name)(q\($0.quality.rawValue))" }.joined(separator: "/")
            voiceLog.notice("voice pick: \(best.name, privacy: .public) quality=\(best.quality.rawValue, privacy: .public) language=\(code, privacy: .public) candidates=\(names, privacy: .public)")
            return Choice(
                voice: best,
                name: best.name,
                isEnhanced: best.quality != .default
            )
        }
        let fallback = AVSpeechSynthesisVoice(language: code)
        voiceLog.error("voice pick: 没有 \(code, privacy: .public) 音色，回落 \(fallback?.name ?? "nil", privacy: .public)")
        return Choice(voice: fallback, name: fallback?.name ?? String(localized: "系统默认"), isEnhanced: false)
    }
}

@MainActor
final class SystemSpeechRenderer: NSObject, SpeechRendering {
    private let synthesizer = AVSpeechSynthesizer()
    private let choice = VoicePicker.best(for: AppLanguage.current)

    private var current: SpeechRequest?
    private var currentUtterance: AVSpeechUtterance?
    private var currentUtteranceID: ObjectIdentifier?
    private var onEvent: ((SpeechOutputEvent) -> Void)?
    private var startedAt: Date?
    private var holdsLease = false
    private var releaseTask: Task<Void, Never>?

    override init() {
        super.init()
        synthesizer.delegate = self
        AudioSessionArbiter.shared.observeInterruptions(of: self) { [weak self] in
            self?.cancel()
        }
    }

    var availability: SpeechAvailability {
        .ready
    }

    var profile: SpeechProfile {
        SpeechProfile(
            engineId: "avspeech",
            voiceName: choice.name,
            charactersPerSecond: 4.2
        )
    }

    func prepare() {}

    func render(_ request: SpeechRequest, on event: @escaping (SpeechOutputEvent) -> Void) {
        // 一个引擎一张嘴。协调器换句前本来会先 cancel，这里兜住「两个协调器
        // 共用一个引擎」的情况（例如试听与训练同时存在）——不掐断的话
        // AVSpeechSynthesizer 会把两句排队念完，听感就是两个音频。
        if current != nil {
            cancel()
        }
        self.onEvent = event
        current = request
        startedAt = Date()
        acquireLease()

        let utterance = AVSpeechUtterance(string: request.text)
        utterance.voice = choice.voice
        utterance.rate = 0.5
        utterance.preUtteranceDelay = 0
        utterance.postUtteranceDelay = 0
        currentUtterance = utterance
        currentUtteranceID = ObjectIdentifier(utterance)
        voiceLog.notice(
            "speak prio=\(request.priority.rawValue, privacy: .public) chars=\(request.text.count, privacy: .public) text=\(request.text, privacy: .public)"
        )
        synthesizer.speak(utterance)
    }

    func cancel() {
        releaseTask?.cancel()
        releaseTask = nil
        guard let current else {
            releaseLease()
            return
        }
        self.current = nil
        currentUtterance = nil
        currentUtteranceID = nil
        // 无条件停。`isSpeaking` 在 speak() 返回瞬间还是 false，用它当开关会漏停，
        // 上一句继续念、下一句已经开始——听感就是两个音频。空闲时调用它没有副作用。
        synthesizer.stopSpeaking(at: .immediate)
        voiceLog.notice("cancel text=\(current.text, privacy: .public)")
        onEvent?(.cancelled(current.id, .stopped))
        releaseLease()
    }

    private func acquireLease() {
        releaseTask?.cancel()
        releaseTask = nil
        guard holdsLease == false else { return }
        AudioSessionArbiter.shared.borrow(.playback)
        holdsLease = true
    }

    private func scheduleRelease() {
        releaseTask?.cancel()
        releaseTask = Task { @MainActor in
            try? await Task.sleep(for: .seconds(2))
            guard Task.isCancelled == false, current == nil else { return }
            releaseLease()
        }
    }

    private func releaseLease() {
        guard holdsLease else { return }
        holdsLease = false
        AudioSessionArbiter.shared.give(.playback)
    }
}

extension SystemSpeechRenderer: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didStart utterance: AVSpeechUtterance
    ) {
        let utteranceID = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard utteranceID == currentUtteranceID, let current else { return }
            onEvent?(.started(current.id))
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didFinish utterance: AVSpeechUtterance
    ) {
        let utteranceID = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard utteranceID == currentUtteranceID, let current else { return }
            let seconds = startedAt.map { Date().timeIntervalSince($0) } ?? 0
            self.current = nil
            currentUtterance = nil
            currentUtteranceID = nil
            startedAt = nil
            voiceLog.notice(
                "done seconds=\(seconds, format: .fixed(precision: 2), privacy: .public) chars=\(current.text.count, privacy: .public) rate=\(Double(current.text.count) / max(seconds, 0.01), format: .fixed(precision: 2), privacy: .public) text=\(current.text, privacy: .public)"
            )
            onEvent?(.finished(current.id, seconds: seconds))
            scheduleRelease()
        }
    }

    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        didCancel utterance: AVSpeechUtterance
    ) {
        let utteranceID = ObjectIdentifier(utterance)
        Task { @MainActor in
            guard utteranceID == currentUtteranceID, let current else { return }
            self.current = nil
            currentUtterance = nil
            currentUtteranceID = nil
            startedAt = nil
            voiceLog.notice("interrupted text=\(current.text, privacy: .public)")
            onEvent?(.cancelled(current.id, .interrupted))
            scheduleRelease()
        }
    }
}
