/// What the sidecar says about a session alongside its history.
///
/// A subset of the sidecar's `sessionSummary` (`agent-chat/server.ts`); fields
/// the native chat doesn't use yet are left out and ignored when decoding.
public struct SidecarSessionSummary: Decodable, Hashable, Sendable {
    /// The session's id, such as `t3-<base64url thread id>`.
    public var id: String
    /// The agent behind the session, such as `claude`.
    public var provider: String
    /// The session's title.
    public var title: String
    /// Whether the agent is working.
    public var status: SessionStatus
    /// `transcript` for a view of an agent running in a cmux terminal or in T3 Code.
    public var mode: String?
    /// `t3` when the agent runs in T3 Code.
    public var source: String?
    /// Why the T3 thread can't be read right now, or nil.
    public var t3Connection: String?
    /// Whether the T3 thread has been read; before that an empty chat is still loading.
    public var t3Synced: Bool?
}
