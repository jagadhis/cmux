/// Why a ``SidecarChatTransport`` couldn't connect.
public enum SidecarChatError: Error, Hashable, Sendable {
    /// Agent Chat is off, or its sidecar couldn't be started or reached.
    case sidecarUnavailable
}
