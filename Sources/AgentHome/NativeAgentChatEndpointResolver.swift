import CmuxSidecarChat
import Foundation

/// Finds the agent-chat sidecar, starting it if needed, for native Agent Chat panes.
///
/// `agentChatBrowserBaseURL` runs behind a gate that turns away concurrent
/// callers, and a restored session can bring back many native chats at once.
/// This resolver shares one lookup among everyone asking while it runs.
@MainActor
final class NativeAgentChatEndpointResolver {
    private var inFlight: Task<URL?, Never>?

    /// The sidecar's endpoint, or nil when Agent Chat is off or its sidecar can't be reached.
    ///
    /// - Parameter tabManager: The window whose config decides how the sidecar starts.
    func endpoint(tabManager: TabManager) async -> SidecarEndpoint? {
        let lookup: Task<URL?, Never>
        if let inFlight {
            lookup = inFlight
        } else {
            lookup = Task { [weak tabManager] in
                guard let tabManager else { return nil }
                return await AppDelegate.shared?.agentChatBrowserBaseURL(tabManager: tabManager, preferredWindow: nil)
            }
            inFlight = lookup
        }
        let url = await lookup.value
        if inFlight == lookup { inFlight = nil }
        return url.map(SidecarEndpoint.init(baseURL:))
    }
}
