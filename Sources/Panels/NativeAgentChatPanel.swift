import AppKit
import CmuxSidecarChat
import Combine
import Foundation

/// A pane showing one T3 thread natively, through the agent-chat sidecar.
///
/// Replaces the hidden browser Agent Home put beside a task's terminal: the
/// transcript is drawn by `CmuxSidecarChatUI` from a ``SidecarChatSession``
/// instead of the sidecar's web page, so a hidden chat holds no web content
/// process and no page tiles. Behind `CmuxFeatureFlags.isNativeAgentChatEnabled`.
@MainActor
final class NativeAgentChatPanel: Panel, ObservableObject {
    let id: UUID
    let stableSurfaceIdentity = PanelStableSurfaceIdentity()
    let panelType: PanelType = .nativeAgentChat

    /// The T3 thread the pane shows.
    private(set) var threadId: String
    /// The thread's chat session; replaced when the pane moves to another thread.
    @Published private(set) var session: SidecarChatSession
    /// Token incremented to trigger the focus flash animation.
    @Published private(set) var focusFlashToken: Int = 0

    private let transport: any SidecarChatTransport

    var displayTitle: String {
        String(localized: "nativeAgentChat.tab.title", defaultValue: "Chat")
    }

    var displayIcon: String? { "bubble.left.and.text.bubble.right" }

    /// Creates the pane; its session connects when the chat first shows.
    ///
    /// - Parameters:
    ///   - threadId: The T3 thread to show.
    ///   - transport: Connects to the sidecar; shared by every session the pane shows.
    init(threadId: String, transport: any SidecarChatTransport) {
        self.id = UUID()
        self.threadId = threadId
        self.transport = transport
        // The view starts the session when the chat first shows, so the
        // chats a session restore brings back don't all subscribe at once.
        self.session = Self.makeSession(threadId: threadId, transport: transport)
    }

    /// Moves the pane to another thread, such as a sub-thread of the same task.
    ///
    /// - Parameter threadId: The T3 thread to show.
    func show(threadId newThreadId: String) {
        guard newThreadId != threadId else { return }
        session.close()
        threadId = newThreadId
        session = Self.makeSession(threadId: newThreadId, transport: transport)
    }

    private static func makeSession(threadId: String, transport: any SidecarChatTransport) -> SidecarChatSession {
        SidecarChatSession(sessionId: T3ChatSessionID(threadId: threadId).description, transport: transport)
    }

    // MARK: - Panel protocol

    func focus() {
        // The composer takes focus itself when the pane appears.
    }

    func unfocus() {}

    func close() {
        session.close()
    }

    func triggerFlash(reason: WorkspaceAttentionFlashReason) {
        _ = reason
        guard NotificationPaneFlashSettings.isEnabled() else { return }
        focusFlashToken += 1
    }
}
