/// One step of the plan an agent keeps for its current turn.
public struct AgentPlanEntry: Codable, Hashable, Sendable {
    /// Where a plan step stands.
    public enum Status: String, Codable, Hashable, Sendable {
        /// Not started.
        case pending
        /// Being worked on.
        case inProgress = "in_progress"
        /// Done.
        case completed
        /// The agent reported a status the sidecar doesn't know.
        case unknown

        public init(from decoder: any Decoder) throws {
            let raw = try decoder.singleValueContainer().decode(String.self)
            self = Status(rawValue: raw) ?? .unknown
        }
    }

    /// The step's text.
    public var text: String
    /// Where the step stands.
    public var status: Status
    /// The agent's priority for the step, when it gives one.
    public var priority: String?

    /// Creates a plan step.
    ///
    /// - Parameters:
    ///   - text: The step's text.
    ///   - status: Where the step stands.
    ///   - priority: The agent's priority for the step, if any.
    public init(text: String, status: Status, priority: String? = nil) {
        self.text = text
        self.status = status
        self.priority = priority
    }
}
