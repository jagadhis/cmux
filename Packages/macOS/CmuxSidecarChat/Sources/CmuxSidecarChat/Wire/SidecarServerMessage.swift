import Foundation

/// A message the agent-chat sidecar sends over the chat WebSocket.
///
/// Covers what a T3 chat needs (`agent-chat/src/session.ts` handles the full
/// set). Anything else decodes as ``ignored(kind:)``, so a newer sidecar never
/// breaks an older app.
public enum SidecarServerMessage: Hashable, Sendable {
    /// The sidecar's greeting, sent first on every connection.
    case hello
    /// The whole history of the subscribed session, replacing anything shown.
    case history(sessionId: String, session: SidecarSessionSummary, events: [AgentEvent])
    /// One more event for a session.
    case event(sessionId: String, event: AgentEvent)
    /// Several more events for a session, in order.
    case events(sessionId: String, events: [AgentEvent])
    /// The session's agent started or stopped working.
    case sessionStatus(sessionId: String, status: SessionStatus)
    /// The session's title changed.
    case sessionTitle(sessionId: String, title: String)
    /// The subscribed session doesn't exist.
    case noSession(sessionId: String)
    /// An operation failed.
    case error(op: String?, message: String)
    /// A message this client doesn't handle yet, kept by kind for diagnostics.
    case ignored(kind: String)

    /// Decodes one WebSocket text frame.
    ///
    /// - Parameter text: The frame, a JSON object with a `kind`.
    /// - Throws: `DecodingError` when the frame isn't a JSON object with a `kind`.
    public init(json text: String) throws {
        self = try JSONDecoder().decode(SidecarServerMessage.self, from: Data(text.utf8))
    }
}

extension SidecarServerMessage: Decodable {
    private enum CodingKeys: String, CodingKey {
        case kind, sessionId, session, events, evt, status, title, op, message
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(String.self, forKey: .kind)
        switch kind {
        case "hello":
            self = .hello
        case "history":
            self = .history(
                sessionId: try container.decode(String.self, forKey: .sessionId),
                session: try container.decode(SidecarSessionSummary.self, forKey: .session),
                events: try container.decode([AgentEvent].self, forKey: .events)
            )
        case "event":
            self = .event(sessionId: try container.decode(String.self, forKey: .sessionId), event: try container.decode(AgentEvent.self, forKey: .evt))
        case "events":
            self = .events(sessionId: try container.decode(String.self, forKey: .sessionId), events: try container.decode([AgentEvent].self, forKey: .events))
        case "session-status":
            self = .sessionStatus(sessionId: try container.decode(String.self, forKey: .sessionId), status: try container.decode(SessionStatus.self, forKey: .status))
        case "session-title":
            self = .sessionTitle(sessionId: try container.decode(String.self, forKey: .sessionId), title: try container.decode(String.self, forKey: .title))
        case "no-session":
            self = .noSession(sessionId: try container.decode(String.self, forKey: .sessionId))
        case "error":
            self = .error(op: try container.decodeIfPresent(String.self, forKey: .op), message: try container.decodeIfPresent(String.self, forKey: .message) ?? "")
        default:
            self = .ignored(kind: kind)
        }
    }
}
