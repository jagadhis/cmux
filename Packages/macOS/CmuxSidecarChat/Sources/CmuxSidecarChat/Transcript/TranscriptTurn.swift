/// One turn of a chat: the prompt, what the agent did, and its reply.
///
/// Built by ``TranscriptTurnGrouping`` from a fold's blocks, matching the
/// agent-chat page's `TurnGroup` (`agent-chat/src/turns.ts`). The chat draws
/// ``activity`` folded behind one summary line and ``assistant`` as the reply.
public struct TranscriptTurn: Hashable, Sendable, Identifiable {
    /// The prompt that started the turn.
    public struct Prompt: Hashable, Sendable {
        /// The prompt's text.
        public var text: String
        /// Images the prompt carried.
        public var images: [ChatImage]
    }

    /// A cmux agent message the agent received in this turn.
    public struct AgentMessage: Hashable, Sendable {
        /// The message's id.
        public var id: String
        /// Who sent it.
        public var from: String
        /// The message.
        public var body: String
    }

    /// The turn's final assistant reply.
    public struct Reply: Hashable, Sendable {
        /// The reply's Markdown.
        public var text: String
        /// Whether the reply is still streaming.
        public var open: Bool
    }

    /// A stable id while the turn's position and prompt stay the same.
    public var id: String
    /// The prompt that started the turn; nil for a prelude or a turn an agent message started.
    public var prompt: Prompt?
    /// cmux agent messages the agent received for this turn.
    public var messages: [AgentMessage]
    /// What the agent did before its reply: tool calls, reasoning, plans,
    /// files, statuses, errors, and any earlier replies the final one superseded.
    public var activity: [TranscriptBlock]
    /// Pages the agent published this turn, shown above its reply.
    public var artifacts: [HtmlArtifact]
    /// The turn's final reply.
    public var reply: Reply?
    /// The turn's stats, once it ended.
    public var footer: String?
    /// Whether the turn is over: it has a footer, or the session isn't running
    /// and nothing in it is still streaming or running.
    public var done: Bool
}
