/// Opens connections to the agent-chat sidecar for a ``SidecarChatSession``.
///
/// The session asks for a new channel each time it (re)connects. The app
/// injects ``SidecarWebSocketTransport``; tests inject a fake that scripts
/// the sidecar's side.
public protocol SidecarChatTransport: Sendable {
    /// Opens one connection.
    ///
    /// - Returns: A live channel.
    /// - Throws: ``SidecarChatError/sidecarUnavailable`` when there is no sidecar
    ///   to connect to, or the underlying connection error.
    func open() async throws -> any SidecarChatChannel
}
