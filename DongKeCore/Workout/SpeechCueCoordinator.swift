import Foundation

@MainActor
public final class SpeechCueCoordinator {
    public var policy: SpeechCuePolicy {
        didSet {
            if policy.allowsSpeech == false {
                stop()
            }
        }
    }

    public private(set) var lastSpokenText: String?
    public private(set) var activeRequest: SpeechRequest?

    private let renderer: SpeechRendering

    public init(policy: SpeechCuePolicy = SpeechCuePolicy(), renderer: SpeechRendering) {
        self.policy = policy
        self.renderer = renderer
    }

    public var isSpeaking: Bool {
        activeRequest != nil
    }

    public var profile: SpeechProfile {
        renderer.profile
    }

    /// `language` 决定台词用哪种语言念：`WorkoutAnnouncement` 只记参数，
    /// 文本在这里才成形。默认中文，既有调用点行为不变。
    public func announce(_ announcement: WorkoutAnnouncement?, language: CoreLanguage = .zhHans) {
        guard policy.allowsSpeech, let announcement else { return }
        let text = announcement.text(in: language).trimmingCharacters(in: .whitespacesAndNewlines)
        guard text.isEmpty == false else { return }

        let request = SpeechRequest(text: text, priority: announcement.priority)
        if let current = activeRequest, request.priority < current.priority {
            return
        }
        if activeRequest != nil {
            renderer.cancel()
        }
        activeRequest = request
        lastSpokenText = text
        renderer.render(request) { [weak self] event in
            self?.receive(event)
        }
    }

    public func stop() {
        activeRequest = nil
        lastSpokenText = nil
        renderer.cancel()
    }

    private func receive(_ event: SpeechOutputEvent) {
        guard let current = activeRequest else { return }
        switch event {
        case .started:
            break
        case let .finished(id, _), let .cancelled(id, _), let .failed(id, _):
            guard id == current.id else { return }
            activeRequest = nil
        }
    }

}
