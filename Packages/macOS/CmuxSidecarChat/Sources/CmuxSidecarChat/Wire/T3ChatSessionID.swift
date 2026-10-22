import Foundation

/// The sidecar's session id for a T3 Code thread: `t3-` and the thread id in base64url.
///
/// T3 thread ids can contain `:` and `%`, which the sidecar's routes don't
/// accept, so it encodes them (`t3SessionId` in `agent-chat/server.ts`).
public struct T3ChatSessionID: Hashable, Sendable, CustomStringConvertible {
    /// The T3 thread id.
    public var threadId: String

    /// Creates the session id for a thread.
    ///
    /// - Parameter threadId: The T3 thread id.
    public init(threadId: String) {
        self.threadId = threadId
    }

    /// Reads a session id back into its thread id.
    ///
    /// - Parameter sessionId: A session id such as `t3-dGhyZWFk`.
    /// - Returns: Nil when `sessionId` isn't a T3 session id.
    public init?(sessionId: String) {
        guard sessionId.hasPrefix("t3-") else { return nil }
        var base64 = String(sessionId.dropFirst(3))
            .replacingOccurrences(of: "-", with: "+")
            .replacingOccurrences(of: "_", with: "/")
        base64 += String(repeating: "=", count: (4 - base64.count % 4) % 4)
        guard let data = Data(base64Encoded: base64), let threadId = String(data: data, encoding: .utf8) else { return nil }
        self.threadId = threadId
    }

    /// The session id, `t3-` and the thread id in unpadded base64url.
    public var description: String {
        let base64 = Data(threadId.utf8).base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
        return "t3-\(base64)"
    }
}
