/// Groups a fold's blocks into ``TranscriptTurn``s.
///
/// A port of the agent-chat page's `groupTurns` (`agent-chat/src/turns.ts`):
/// a user prompt starts a turn; an agent message joins the prompt it arrived
/// with, or starts a turn when it woke or continued the agent; the last
/// assistant block is the reply and any earlier one moves into the activity.
public struct TranscriptTurnGrouping: Sendable {
    /// Creates a grouping.
    public init() {}

    /// Groups blocks into turns.
    ///
    /// - Parameters:
    ///   - blocks: A fold's blocks, oldest first.
    ///   - status: The session's status, which decides whether the last turn is done.
    /// - Returns: The turns, oldest first.
    public func turns(of blocks: [TranscriptBlock], status: SessionStatus?) -> [TranscriptTurn] {
        var groups: [TranscriptTurn] = []
        var current: TranscriptTurn?
        var pendingReplyIndex: Int?

        func push() {
            guard let turn = current else { return }
            if turn.prompt != nil || !turn.messages.isEmpty || !turn.activity.isEmpty
                || !turn.artifacts.isEmpty || turn.reply != nil || turn.footer != nil {
                groups.append(turn)
            }
        }
        func emptyTurn(id: String) -> TranscriptTurn {
            TranscriptTurn(id: id, prompt: nil, messages: [], activity: [], artifacts: [], reply: nil, footer: nil, done: false)
        }

        for block in blocks {
            switch block {
            case .user(let text, let images):
                push()
                var turn = emptyTurn(id: "turn-\(groups.count)-\(Self.jsPrefix(text, 24))")
                turn.prompt = .init(text: text, images: images)
                current = turn
                pendingReplyIndex = nil
                continue
            case .message(let id, let from, let body):
                // A message joins the prompt it arrived with. One that woke an idle
                // agent, or continued it after a reply, starts the turn it caused.
                if current == nil || current?.reply != nil || current?.footer != nil || current?.activity.isEmpty == false {
                    push()
                    current = emptyTurn(id: "turn-\(groups.count)-message-\(id)")
                    pendingReplyIndex = nil
                }
                current?.messages.append(.init(id: id, from: from, body: body))
                continue
            default:
                break
            }
            if current == nil {
                current = emptyTurn(id: "turn-\(groups.count)-prelude")
                pendingReplyIndex = nil
            }
            switch block {
            case .assistant(let text, let open):
                // An earlier reply in the same turn becomes activity, where it sat.
                if let earlier = current?.reply, let activityCount = current?.activity.count {
                    let index = min(pendingReplyIndex ?? activityCount, activityCount)
                    current?.activity.insert(.assistant(text: earlier.text, open: earlier.open), at: index)
                }
                current?.reply = .init(text: text, open: open)
                pendingReplyIndex = current?.activity.count
            case .footer(let text):
                current?.footer = text
            case .html(let artifact):
                current?.artifacts.append(artifact)
            default:
                current?.activity.append(block)
            }
        }
        push()

        return groups.enumerated().map { index, group in
            var turn = group
            turn.id = "\(index):\(group.id)"
            let stillWorking = group.activity.contains { block in
                switch block {
                case .tool(let call): call.status == .running
                case .assistant(_, let open): open
                default: false
                }
            }
            turn.done = group.footer != nil || (status != .running && group.reply?.open != true && !stillWorking)
            return turn
        }
    }

    /// The first `count` UTF-16 code units of `text`, as JavaScript's `slice` takes them,
    /// so turn ids match the page's.
    static func jsPrefix(_ text: String, _ count: Int) -> String {
        let units = Array(text.utf16.prefix(count))
        return String(decoding: units, as: UTF16.self)
    }
}
