/// Folds a session's ``AgentEvent``s into the ``TranscriptBlock``s a chat draws.
///
/// A port of the agent-chat page's `foldEvent` (`agent-chat/src/session.ts`)
/// that mutates in place instead of copying the array on every event, so a
/// streamed reply costs one string append per delta. Shared fixtures in
/// `agent-chat/test/fixtures/transcript/` keep the two in step.
///
/// ```swift
/// var fold = TranscriptFold()
/// fold.replaceHistory(history.events)
/// fold.apply(.delta(text: "Hello"))
/// let turns = TranscriptTurnGrouping().turns(of: fold.blocks, status: .running)
/// ```
public struct TranscriptFold: Hashable, Sendable {
    /// The folded blocks, oldest first.
    public private(set) var blocks: [TranscriptBlock] = []

    /// Creates an empty fold.
    public init() {}

    /// Replaces everything folded so far with a full history.
    ///
    /// - Parameter events: The session's events, oldest first, as a `history` message carries them.
    public mutating func replaceHistory(_ events: [AgentEvent]) {
        blocks = []
        blocks.reserveCapacity(events.count)
        for event in events { apply(event) }
    }

    /// Folds one more event into the blocks.
    ///
    /// - Parameter event: The event, in the order the sidecar sent it.
    public mutating func apply(_ event: AgentEvent) {
        switch event {
        case .user(let text, let images):
            closeStreaming()
            blocks.append(.user(text: text, images: images))
        case .htmlRender(let artifact):
            closeStreaming()
            blocks.append(.html(artifact: artifact))
        case .agentMessage(let id, let from, let body):
            closeStreaming()
            blocks.append(.message(id: id, from: from, body: body))
        case .delta(let text):
            if case .assistant(let current, true)? = blocks.last {
                blocks[blocks.count - 1] = .assistant(text: current + text, open: true)
            } else {
                closeStreaming()
                blocks.append(.assistant(text: text, open: true))
            }
        case .assistant(let text):
            if case .assistant(_, true)? = blocks.last {
                blocks[blocks.count - 1] = .assistant(text: text, open: false)
            } else {
                closeStreaming()
                blocks.append(.assistant(text: text, open: false))
            }
        case .thinking(let text):
            if case .thinking(let current, true)? = blocks.last {
                blocks[blocks.count - 1] = .thinking(text: current + text, open: true)
            } else {
                closeStreaming()
                blocks.append(.thinking(text: text, open: true))
            }
        case .toolStart(let toolId, let name, let detail):
            closeStreaming()
            blocks.append(.tool(ToolCall(toolId: toolId, name: name.isEmpty ? "tool" : name, detail: detail, status: .running)))
        case .toolEnd(let toolId, _, let detail, let ok):
            for index in blocks.indices {
                guard case .tool(var call) = blocks[index], call.toolId == toolId else { continue }
                call.status = ok == false ? .fail : .ok
                if let detail, !detail.isEmpty { call.out = detail }
                blocks[index] = .tool(call)
            }
        case .done(let stats):
            closeStreaming()
            blocks.append(.footer(text: stats ?? ""))
        case .filesChanged(let files):
            let revision = String(blocks.reduce(into: 1) { count, block in
                if case .files = block { count += 1 }
            })
            closeStreaming()
            blocks.append(.files(files: files, revision: revision))
        case .error(let message, _):
            closeStreaming()
            blocks.append(.error(text: message))
        case .status(let text):
            closeStreaming()
            blocks.append(.status(text: text))
        case .plan(let entries):
            closeStreaming()
            // One plan per turn: a newer plan replaces the turn's earlier one in place.
            let turnStart = (blocks.lastIndex { if case .user = $0 { true } else { false } }).map { $0 + 1 } ?? 0
            let existing = blocks[turnStart...].firstIndex { if case .plan = $0 { true } else { false } }
            if let existing {
                blocks[existing] = .plan(entries: entries)
            } else {
                blocks.append(.plan(entries: entries))
            }
        case .ignored:
            break
        }
    }

    /// Closes a streaming assistant or reasoning block, so the next text starts a new one.
    private mutating func closeStreaming() {
        switch blocks.last {
        case .assistant(let text, true)?:
            blocks[blocks.count - 1] = .assistant(text: text, open: false)
        case .thinking(let text, true)?:
            blocks[blocks.count - 1] = .thinking(text: text, open: false)
        default:
            break
        }
    }
}
