/// JSON in the shape of the agent-chat page's `Block`, used by fixtures shared
/// with the page's tests and by anything that caches a folded transcript.
extension TranscriptBlock: Codable {
    private enum CodingKeys: String, CodingKey {
        case kind, text, images, artifact, id, from, body, open, toolId, name, detail, status, out, entries, files, revision
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let kind = try container.decode(String.self, forKey: .kind)
        switch kind {
        case "user":
            self = .user(
                text: try container.decode(String.self, forKey: .text),
                images: try container.decodeIfPresent([ChatImage].self, forKey: .images) ?? []
            )
        case "html":
            self = .html(artifact: try container.decode(HtmlArtifact.self, forKey: .artifact))
        case "message":
            self = .message(
                id: try container.decode(String.self, forKey: .id),
                from: try container.decode(String.self, forKey: .from),
                body: try container.decode(String.self, forKey: .body)
            )
        case "assistant":
            self = .assistant(text: try container.decode(String.self, forKey: .text), open: try container.decode(Bool.self, forKey: .open))
        case "thinking":
            self = .thinking(text: try container.decode(String.self, forKey: .text), open: try container.decode(Bool.self, forKey: .open))
        case "tool":
            self = .tool(ToolCall(
                toolId: try container.decode(String.self, forKey: .toolId),
                name: try container.decode(String.self, forKey: .name),
                detail: try container.decodeIfPresent(String.self, forKey: .detail),
                status: try container.decode(ToolCall.Status.self, forKey: .status),
                out: try container.decodeIfPresent(String.self, forKey: .out)
            ))
        case "status":
            self = .status(text: try container.decode(String.self, forKey: .text))
        case "plan":
            self = .plan(entries: try container.decode([AgentPlanEntry].self, forKey: .entries))
        case "error":
            self = .error(text: try container.decode(String.self, forKey: .text))
        case "footer":
            self = .footer(text: try container.decode(String.self, forKey: .text))
        case "files":
            self = .files(
                files: try container.decode([ChangedFile].self, forKey: .files),
                revision: try container.decodeIfPresent(String.self, forKey: .revision)
            )
        default:
            throw DecodingError.dataCorruptedError(forKey: .kind, in: container, debugDescription: "Unknown block kind \(kind)")
        }
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        switch self {
        case .user(let text, let images):
            try container.encode("user", forKey: .kind)
            try container.encode(text, forKey: .text)
            if !images.isEmpty { try container.encode(images, forKey: .images) }
        case .html(let artifact):
            try container.encode("html", forKey: .kind)
            try container.encode(artifact, forKey: .artifact)
        case .message(let id, let from, let body):
            try container.encode("message", forKey: .kind)
            try container.encode(id, forKey: .id)
            try container.encode(from, forKey: .from)
            try container.encode(body, forKey: .body)
        case .assistant(let text, let open):
            try container.encode("assistant", forKey: .kind)
            try container.encode(text, forKey: .text)
            try container.encode(open, forKey: .open)
        case .thinking(let text, let open):
            try container.encode("thinking", forKey: .kind)
            try container.encode(text, forKey: .text)
            try container.encode(open, forKey: .open)
        case .tool(let call):
            try container.encode("tool", forKey: .kind)
            try container.encode(call.toolId, forKey: .toolId)
            try container.encode(call.name, forKey: .name)
            try container.encodeIfPresent(call.detail, forKey: .detail)
            try container.encode(call.status, forKey: .status)
            try container.encodeIfPresent(call.out, forKey: .out)
        case .status(let text):
            try container.encode("status", forKey: .kind)
            try container.encode(text, forKey: .text)
        case .plan(let entries):
            try container.encode("plan", forKey: .kind)
            try container.encode(entries, forKey: .entries)
        case .error(let text):
            try container.encode("error", forKey: .kind)
            try container.encode(text, forKey: .text)
        case .footer(let text):
            try container.encode("footer", forKey: .kind)
            try container.encode(text, forKey: .text)
        case .files(let files, let revision):
            try container.encode("files", forKey: .kind)
            try container.encode(files, forKey: .files)
            try container.encodeIfPresent(revision, forKey: .revision)
        }
    }
}
