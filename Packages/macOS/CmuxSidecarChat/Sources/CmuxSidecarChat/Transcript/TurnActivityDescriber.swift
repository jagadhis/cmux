import Foundation

/// Describes a turn's activity in words: the folded summary line and each row inside it.
///
/// A port of the agent-chat page's `summarizeTurnActivity`, `activityRowLabel`
/// and `isShellCommandTool` (`agent-chat/src/turns.ts`), so the native chat and
/// the page say the same thing about the same turn.
///
/// ```swift
/// TurnActivityDescriber().summary(of: turn.activity)
/// // "Edited 2 files, read 1 file, searched code, listed files, and ran 3 commands"
/// ```
public struct TurnActivityDescriber: Sendable {
    /// Structured tools (Claude Code's Read/Edit/Grep, Codex's apply_patch, MCP
    /// tools) are not shell commands. Everything else is a command: Claude's
    /// Bash, Codex's exec_command, and adapters that name the tool after the program.
    private static let structuredTools: Set<String> = [
        "Read", "Write", "Edit", "MultiEdit", "NotebookEdit", "NotebookRead", "Grep", "Glob", "LS",
        "WebFetch", "WebSearch", "Task", "Agent", "TodoWrite", "TodoRead", "Skill", "ToolSearch", "ExitPlanMode",
        "apply_patch", "update_plan", "view_image", "web_search", "spawn_agent",
    ]
    /// Shell wrappers read better as the command itself.
    private static let shellWrapperTools: Set<String> = ["Bash", "bash", "shell", "exec_command", "local_shell"]

    private enum Verb {
        case read, searched, listed, edited

        var pattern: NSRegularExpression {
            switch self {
            case .read: Self.readPattern
            case .searched: Self.searchPattern
            case .listed: Self.listPattern
            case .edited: Self.editPattern
            }
        }

        // ASCII word boundaries, as JavaScript's `\b` draws them.
        private static let readPattern = try! NSRegularExpression(pattern: #"\b(read|cat|sed|nl|open)\b"#)
        private static let searchPattern = try! NSRegularExpression(pattern: #"\b(rg|grep|search)\b"#)
        private static let listPattern = try! NSRegularExpression(pattern: #"\b(ls|find|list)\b"#)
        private static let editPattern = try! NSRegularExpression(pattern: #"\b(edit|write|apply_patch|patch)\b"#)

        func matches(_ text: String) -> Bool {
            pattern.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) != nil
        }
    }

    /// Creates a describer.
    public init() {}

    /// Whether a tool is a shell command rather than a structured or MCP tool.
    ///
    /// - Parameter name: The tool's name.
    /// - Returns: `true` for commands such as `Bash`, `exec_command` or `cargo`.
    public func isShellCommandTool(_ name: String) -> Bool {
        !Self.structuredTools.contains(name) && !name.hasPrefix("mcp__")
    }

    /// The one-line summary a folded turn shows, such as "Edited 2 files and ran 3 commands".
    ///
    /// - Parameter activity: A turn's ``TranscriptTurn/activity``.
    /// - Returns: The summary, sentence-cased; "No activity" when there is none.
    public func summary(of activity: [TranscriptBlock]) -> String {
        var edited = 0, read = 0, commands = 0, other = 0, tools = 0
        var searched = false, listed = false
        for block in activity {
            switch block {
            case .assistant:
                continue
            case .files(let files, _):
                edited += files.count
            case .tool(let call):
                let shell = isShellCommandTool(call.name)
                if shell { commands += 1 }
                let text = "\(call.name) \(call.detail ?? "")".lowercased()
                if Verb.read.matches(text) { read += 1 }
                else if Verb.searched.matches(text) { searched = true }
                else if Verb.listed.matches(text) { listed = true }
                else if Verb.edited.matches(text) { edited += 1 }
                else if !shell { tools += 1 }
            default:
                other += 1
            }
        }
        var parts: [String] = []
        if edited > 0 { parts.append("edited \(Self.plural(edited, "file"))") }
        if read > 0 { parts.append("read \(Self.plural(read, "file"))") }
        if searched { parts.append("searched code") }
        if listed { parts.append("listed files") }
        if commands > 0 { parts.append("ran \(Self.plural(commands, "command"))") }
        if tools > 0 { parts.append("used \(Self.plural(tools, "tool"))") }
        if commands == 0, tools == 0, other > 0 { parts.append("processed \(Self.plural(other, "event"))") }
        return Self.sentenceCase(Self.joinSentence(parts))
    }

    /// The label for one row inside a folded turn, such as "Ran swift test" or "Read Package.swift".
    ///
    /// - Parameter block: One of a turn's activity blocks.
    /// - Returns: The row's label.
    public func rowLabel(for block: TranscriptBlock) -> String {
        switch block {
        case .tool(let call):
            let name = call.name.isEmpty ? "tool" : call.name
            let detail = call.detail.map { $0.isEmpty ? "" : " \($0)" } ?? ""
            let trimmed = detail.trimmingCharacters(in: .whitespaces)
            let lower = "\(name)\(detail)".lowercased()
            if Verb.searched.matches(lower) { return "Searched \(trimmed.isEmpty ? name : trimmed)" }
            if Verb.read.matches(lower) { return "Read \(trimmed.isEmpty ? name : trimmed)" }
            if Verb.listed.matches(lower) { return "Listed \(trimmed.isEmpty ? name : trimmed)" }
            if Verb.edited.matches(lower) { return "Edited \(trimmed.isEmpty ? name : trimmed)" }
            if Self.shellWrapperTools.contains(name), let command = call.detail, !command.isEmpty { return "Ran \(command)" }
            return "\(isShellCommandTool(name) ? "Ran" : "Used") \(name)\(detail)"
        case .files(let files, _):
            return "Edited \(Self.plural(files.count, "file"))"
        case .thinking:
            return "Reasoned"
        case .assistant:
            return "Assistant"
        case .status(let text):
            return text
        case .error:
            return "Error"
        default:
            return "Activity"
        }
    }

    private static func plural(_ count: Int, _ one: String) -> String {
        "\(count) \(count == 1 ? one : one + "s")"
    }

    private static func joinSentence(_ parts: [String]) -> String {
        switch parts.count {
        case 0: "No activity"
        case 1: parts[0]
        case 2: "\(parts[0]) and \(parts[1])"
        default: "\(parts.dropLast().joined(separator: ", ")), and \(parts[parts.count - 1])"
        }
    }

    private static func sentenceCase(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }
}
