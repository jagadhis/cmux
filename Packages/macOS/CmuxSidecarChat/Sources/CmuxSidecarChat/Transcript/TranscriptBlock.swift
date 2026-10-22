/// One drawn element of a chat transcript, folded from ``AgentEvent``s.
///
/// Mirrors the agent-chat page's `Block` (`agent-chat/src/session.ts`) case for
/// case, and encodes to the same JSON, so the page and the native chat can be
/// checked against the same fixtures.
public enum TranscriptBlock: Hashable, Sendable {
    /// The user's prompt.
    case user(text: String, images: [ChatImage])
    /// A page the agent published.
    case html(artifact: HtmlArtifact)
    /// A cmux agent message the agent received.
    case message(id: String, from: String, body: String)
    /// Assistant text; `open` while it is still streaming.
    case assistant(text: String, open: Bool)
    /// Reasoning text; `open` while it is still streaming.
    case thinking(text: String, open: Bool)
    /// A tool call.
    case tool(ToolCall)
    /// A status line.
    case status(text: String)
    /// The turn's plan.
    case plan(entries: [AgentPlanEntry])
    /// An error.
    case error(text: String)
    /// The end of a turn, with its stats.
    case footer(text: String)
    /// Files the turn changed; `revision` counts the file lists so far, from 1.
    case files(files: [ChangedFile], revision: String?)

    /// Whether this is a streaming assistant or reasoning block that later
    /// text joins.
    var isOpenStream: Bool {
        switch self {
        case .assistant(_, let open), .thinking(_, let open): open
        default: false
        }
    }
}
