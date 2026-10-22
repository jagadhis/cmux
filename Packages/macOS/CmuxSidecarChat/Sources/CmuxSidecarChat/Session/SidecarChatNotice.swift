/// A problem a chat shows above its composer.
public enum SidecarChatNotice: Hashable, Sendable {
    /// The last prompt didn't reach the sidecar; the session is reconnecting.
    case sendFailed
    /// The sidecar's own explanation, such as T3 not running or a token it refused.
    case sidecar(String)
}
