/// An image in a chat message, as the agent-chat sidecar describes it.
///
/// `url` is a path on the sidecar below its token prefix, for example
/// `/api/t3/attachments/<id>`, so it resolves against ``SidecarEndpoint``.
public struct ChatImage: Codable, Hashable, Sendable {
    /// The image's path on the sidecar, below the token prefix.
    public var url: String
    /// The file name to show and to save under.
    public var name: String

    /// Creates an image reference.
    ///
    /// - Parameters:
    ///   - url: The image's path on the sidecar, below the token prefix.
    ///   - name: The file name to show and to save under.
    public init(url: String, name: String) {
        self.url = url
        self.name = name
    }
}
