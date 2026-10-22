/// One event in a chat session's history, as the agent-chat sidecar sends it.
///
/// Every agent adapter in the sidecar (T3, Claude, Codex, ACP, terminal
/// transcripts) normalizes into this schema (`agent-chat/types.ts`). Events the
/// transcript doesn't draw (`meta`, `routing`, `options`, `commands`, and kinds
/// added later) decode as ``ignored(kind:)`` so a newer sidecar never breaks
/// an older app.
public enum AgentEvent: Hashable, Sendable {
    /// The user's prompt, with any images it carried.
    case user(text: String, images: [ChatImage])
    /// A cmux agent message the agent received (`cmux agent message`).
    case agentMessage(id: String, from: String, body: String)
    /// A status line, such as a truncation notice.
    case status(text: String)
    /// The agent's plan for the current turn, replacing any earlier one.
    case plan(entries: [AgentPlanEntry])
    /// Streamed assistant text, appended to the open reply.
    case delta(text: String)
    /// A whole assistant reply, replacing the open reply's text.
    case assistant(text: String)
    /// Streamed reasoning text, appended to the open reasoning block.
    case thinking(text: String)
    /// A tool call started.
    case toolStart(toolId: String, name: String, detail: String?)
    /// A tool call ended; `ok == false` means it failed.
    case toolEnd(toolId: String, name: String?, detail: String?, ok: Bool?)
    /// The turn finished, with optional stats such as duration and tokens.
    case done(stats: String?)
    /// Files the turn changed.
    case filesChanged(files: [ChangedFile])
    /// A page the agent published for the reader.
    case htmlRender(artifact: HtmlArtifact)
    /// An error, with the prompt a failed send carried, which never reached the agent.
    case error(message: String, prompt: String?)
    /// An event the transcript doesn't draw, kept by kind for diagnostics.
    case ignored(kind: String)
}

extension AgentEvent: Decodable {
    private enum CodingKeys: String, CodingKey {
        case kind, text, images, id, from, body, entries, toolId, name, detail, ok, stats, files, artifact, message, prompt
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(String.self, forKey: .kind)
        switch kind {
        case "user":
            self = .user(
                text: try container.decodeIfPresent(String.self, forKey: .text) ?? "",
                images: try container.decodeIfPresent([ChatImage].self, forKey: .images) ?? []
            )
        case "agent-message":
            self = .agentMessage(
                id: try container.decode(String.self, forKey: .id),
                from: try container.decodeIfPresent(String.self, forKey: .from) ?? "",
                body: try container.decodeIfPresent(String.self, forKey: .body) ?? ""
            )
        case "status":
            self = .status(text: try container.decodeIfPresent(String.self, forKey: .text) ?? "")
        case "plan":
            self = .plan(entries: try container.decodeIfPresent([AgentPlanEntry].self, forKey: .entries) ?? [])
        case "delta":
            self = .delta(text: try container.decodeIfPresent(String.self, forKey: .text) ?? "")
        case "assistant":
            self = .assistant(text: try container.decodeIfPresent(String.self, forKey: .text) ?? "")
        case "thinking":
            self = .thinking(text: try container.decodeIfPresent(String.self, forKey: .text) ?? "")
        case "tool-start":
            self = .toolStart(
                toolId: try container.decode(String.self, forKey: .toolId),
                name: try container.decodeIfPresent(String.self, forKey: .name) ?? "",
                detail: try container.decodeIfPresent(String.self, forKey: .detail)
            )
        case "tool-end":
            self = .toolEnd(
                toolId: try container.decode(String.self, forKey: .toolId),
                name: try container.decodeIfPresent(String.self, forKey: .name),
                detail: try container.decodeIfPresent(String.self, forKey: .detail),
                ok: try container.decodeIfPresent(Bool.self, forKey: .ok)
            )
        case "done":
            self = .done(stats: try container.decodeIfPresent(String.self, forKey: .stats))
        case "files-changed":
            self = .filesChanged(files: try container.decodeIfPresent([ChangedFile].self, forKey: .files) ?? [])
        case "html-render":
            self = .htmlRender(artifact: try container.decode(HtmlArtifact.self, forKey: .artifact))
        case "error":
            self = .error(
                message: try container.decodeIfPresent(String.self, forKey: .message) ?? "",
                prompt: try container.decodeIfPresent(String.self, forKey: .prompt)
            )
        default:
            self = .ignored(kind: kind)
        }
    }
}
