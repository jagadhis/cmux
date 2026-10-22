import Foundation

/// What a native Agent Chat pane saves in the session file: the thread it shows.
struct SessionNativeAgentChatPanelSnapshot: Codable, Sendable {
    var threadId: String
}
