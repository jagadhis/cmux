/// One open connection to the agent-chat sidecar.
///
/// ``messages`` ends when the connection closes, and throws when it fails;
/// either way the session opens a new channel.
public protocol SidecarChatChannel: Sendable {
    /// The sidecar's messages, decoded, in the order they arrived.
    var messages: AsyncThrowingStream<SidecarServerMessage, any Error> { get }

    /// Sends one message.
    ///
    /// - Parameter message: The message to send.
    /// - Throws: The connection's error when the send fails.
    func send(_ message: SidecarClientMessage) async throws

    /// Closes the connection, which ends ``messages``.
    func close() async
}
