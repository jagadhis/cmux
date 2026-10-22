import Foundation

/// Connects to the agent-chat sidecar's chat WebSocket with `URLSessionWebSocketTask`.
///
/// The endpoint is resolved on every connect, so a sidecar that restarted on
/// another port, or that only starts when the chat first opens, is found again.
public struct SidecarWebSocketTransport: SidecarChatTransport {
    private let endpoint: @Sendable () async -> SidecarEndpoint?
    private let session: URLSession

    /// Creates a transport.
    ///
    /// - Parameters:
    ///   - session: The URL session that opens sockets. Defaults to `.shared`.
    ///   - endpoint: Finds the sidecar, starting it if needed; nil when Agent Chat is unavailable.
    public init(session: URLSession = .shared, endpoint: @escaping @Sendable () async -> SidecarEndpoint?) {
        self.session = session
        self.endpoint = endpoint
    }

    public func open() async throws -> any SidecarChatChannel {
        guard let endpoint = await endpoint() else { throw SidecarChatError.sidecarUnavailable }
        let channel = SidecarWebSocketChannel(task: session.webSocketTask(with: endpoint.webSocketURL))
        await channel.start()
        return channel
    }
}
