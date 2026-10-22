/// Whether a chat session's agent is working.
public enum SessionStatus: String, Codable, Hashable, Sendable {
    /// Waiting for the user.
    case idle
    /// Working on a turn.
    case running
    /// The agent process ended.
    case exited
    /// The session failed.
    case error

    public init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = SessionStatus(rawValue: raw) ?? .idle
    }
}
