import Foundation

/// A message the native chat sends the agent-chat sidecar over the chat WebSocket.
///
/// The `op`s match `agent-chat/server.ts`; the sidecar accepts a connection
/// without an `Origin` header, which is how a native client connects.
public enum SidecarClientMessage: Hashable, Sendable {
    /// Subscribe this socket to a session; the sidecar answers with its `history`.
    /// A socket follows one session at a time, so subscribing again moves it.
    case subscribe(sessionId: String)
    /// Send the user's prompt; `requestId` lets the sidecar drop a retried send.
    case send(sessionId: String, requestId: String, prompt: String)
    /// Interrupt the agent's current turn.
    case stop(sessionId: String)

    /// The message as one WebSocket text frame.
    ///
    /// - Returns: A JSON object with an `op`.
    public func json() -> String {
        let object: [String: String] = switch self {
        case .subscribe(let sessionId): ["op": "subscribe", "sessionId": sessionId]
        case .send(let sessionId, let requestId, let prompt): ["op": "send", "sessionId": sessionId, "requestId": requestId, "prompt": prompt]
        case .stop(let sessionId): ["op": "stop", "sessionId": sessionId]
        }
        let data = (try? JSONSerialization.data(withJSONObject: object, options: [.sortedKeys])) ?? Data("{}".utf8)
        return String(decoding: data, as: UTF8.self)
    }
}
