import Foundation

public enum ProTier: Equatable, Sendable {
    case free
    case pro(source: ProSource)
}

public enum ProSource: String, Codable, Sendable {
    case subscription
    case lifetime
}
