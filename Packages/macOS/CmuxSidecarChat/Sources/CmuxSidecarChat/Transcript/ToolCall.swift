/// A tool call in a turn's activity: a command, a file read, an edit, an MCP tool.
public struct ToolCall: Hashable, Sendable {
    /// Where the call stands.
    public enum Status: String, Codable, Hashable, Sendable {
        /// Still running.
        case running
        /// Finished.
        case ok
        /// Failed.
        case fail
    }

    /// The adapter's id for the call, which pairs its start with its end.
    public var toolId: String
    /// The tool's name, such as `Bash`, `Read` or `exec_command`.
    public var name: String
    /// What the call worked on, such as the command line or the file path.
    public var detail: String?
    /// Where the call stands.
    public var status: Status
    /// The call's output, once it ended with any.
    public var out: String?

    /// Creates a tool call.
    ///
    /// - Parameters:
    ///   - toolId: The adapter's id for the call.
    ///   - name: The tool's name.
    ///   - detail: What the call worked on, if known.
    ///   - status: Where the call stands.
    ///   - out: The call's output, if any.
    public init(toolId: String, name: String, detail: String? = nil, status: Status, out: String? = nil) {
        self.toolId = toolId
        self.name = name
        self.detail = detail
        self.status = status
        self.out = out
    }
}
