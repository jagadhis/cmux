import Foundation

/// Where an agent-chat sidecar listens, including its auth token.
///
/// The sidecar puts its token in the first path segment, so the base URL Agent
/// Home already uses (`http://127.0.0.1:<port>/<token>/`) is all a client needs.
public struct SidecarEndpoint: Hashable, Sendable {
    /// The sidecar's base URL, ending in `/`, with the token as its first path segment.
    public var baseURL: URL

    /// Creates an endpoint.
    ///
    /// - Parameter baseURL: The sidecar's base URL with its token, such as
    ///   `http://127.0.0.1:60153/<token>/`. A missing trailing `/` is added.
    public init(baseURL: URL) {
        let string = baseURL.absoluteString
        self.baseURL = string.hasSuffix("/") ? baseURL : URL(string: string + "/") ?? baseURL
    }

    /// The chat WebSocket's URL: `ws://…/<token>/ws`.
    public var webSocketURL: URL {
        var components = URLComponents(url: baseURL.appendingPathComponent("ws"), resolvingAgainstBaseURL: false)!
        components.scheme = components.scheme == "https" ? "wss" : "ws"
        components.query = nil
        return components.url!
    }

    /// A sidecar path, such as an image's `/api/t3/attachments/<id>`, as a full URL below the token.
    ///
    /// - Parameter path: The path the sidecar sent, with or without a leading `/`.
    /// - Returns: The URL, or nil when `path` can't form one.
    public func resolve(_ path: String) -> URL? {
        URL(string: path.hasPrefix("/") ? String(path.dropFirst()) : path, relativeTo: baseURL)?.absoluteURL
    }
}
