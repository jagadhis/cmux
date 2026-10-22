import Bonsplit
import CmuxAgentHome
import CmuxSidecarChat
import CmuxWorkspaces
import Foundation

/// Native Agent Chat pane factories: the split Agent Home puts beside a task's
/// terminal, and the in-pane surface session restore recreates. Mirrors the
/// simulator and todo pane factories; lives in its own file because
/// `Workspace.swift` sits at its file-length budget.
extension Workspace {
    /// Creates a native chat for a T3 thread in a new split beside `panelId`.
    @discardableResult
    func newNativeAgentChatSplit(
        from panelId: UUID,
        threadId: String,
        orientation: SplitOrientation,
        insertFirst: Bool = false,
        focus: Bool = true,
        initialDividerPosition: CGFloat? = nil
    ) -> NativeAgentChatPanel? {
        guard !isRetiredFromOwningTabManager,
              let sourceTabId = surfaceIdFromPanelId(panelId),
              let sourcePaneId = bonsplitController.allPaneIds.first(where: { paneId in
                  bonsplitController.tabs(inPane: paneId).contains(where: { $0.id == sourceTabId })
              }),
              admitsSplitSpacePreflight(
                  splitting: sourcePaneId,
                  orientation: orientation,
                  dividerPosition: initialDividerPosition
              ) else {
            return nil
        }

        let panel = NativeAgentChatPanel(threadId: threadId, transport: makeNativeAgentChatTransport())
        panels[panel.id] = panel
        panelTitles[panel.id] = panel.displayTitle
        let tab = Bonsplit.Tab(
            title: panel.displayTitle,
            icon: panel.displayIcon,
            kind: SurfaceKind.nativeAgentChat.rawValue,
            isDirty: false,
            isLoading: false,
            isPinned: false
        )
        bindSurface(tab.id, toPanelId: panel.id)
        let previousFocusedPanelId = focusedPanelId
        let previousHostedView = focusedTerminalInputTarget()?.panel.hostedView

        isProgrammaticSplit = true
        defer { isProgrammaticSplit = false }
        guard let newPaneId = withSplitSpaceDividerPosition(initialDividerPosition, {
            bonsplitController.splitPane(
                sourcePaneId,
                orientation: orientation,
                withTab: tab,
                insertFirst: insertFirst,
                initialDividerPosition: initialDividerPosition
            )
        }) else {
            removeSurfaceMapping(forSurfaceId: tab.id)
            panels.removeValue(forKey: panel.id)
            panelTitles.removeValue(forKey: panel.id)
            panel.close()
            return nil
        }

        publishCmuxSplitCreated(
            newPaneId,
            sourcePaneId: sourcePaneId,
            orientation: orientation,
            surfaceId: panel.id,
            kind: SurfaceKind.nativeAgentChat.rawValue,
            origin: "native_agent_chat_split",
            focused: focus
        )

        if focus {
            suppressReparentFocusUntilLayoutFollowUp(
                previousHostedView,
                reason: "workspace.nativeAgentChatSplitReparent"
            )
            focusPanel(panel.id, previousHostedView: previousHostedView)
        } else {
            preserveFocusAfterNonFocusSplit(
                preferredPanelId: previousFocusedPanelId,
                splitPanelId: panel.id,
                previousHostedView: previousHostedView
            )
        }
        return panel
    }

    /// Creates a native chat as a tab in an existing pane, as session restore does.
    @discardableResult
    func newNativeAgentChatSurface(inPane paneId: PaneID, threadId: String, focus: Bool? = nil) -> NativeAgentChatPanel? {
        guard !isRetiredFromOwningTabManager else { return nil }
        let shouldFocusNewTab = focus ?? (bonsplitController.focusedPaneId == paneId)
        let previousFocusedPanelId = focusedPanelId
        let previousHostedView = focusedTerminalInputTarget()?.panel.hostedView

        let panel = NativeAgentChatPanel(threadId: threadId, transport: makeNativeAgentChatTransport())
        panels[panel.id] = panel
        panelTitles[panel.id] = panel.displayTitle
        guard let newTabId = bonsplitController.createTab(
            title: panel.displayTitle,
            icon: panel.displayIcon,
            kind: SurfaceKind.nativeAgentChat.rawValue,
            isDirty: false,
            isLoading: false,
            isPinned: false,
            inPane: paneId
        ) else {
            panels.removeValue(forKey: panel.id)
            panelTitles.removeValue(forKey: panel.id)
            panel.close()
            return nil
        }
        bindSurface(newTabId, toPanelId: panel.id)
        publishCmuxSurfaceCreated(
            panel.id,
            paneId: paneId,
            kind: SurfaceKind.nativeAgentChat.rawValue,
            origin: "native_agent_chat_tab",
            focused: shouldFocusNewTab
        )
        if shouldFocusNewTab {
            bonsplitController.focusPane(paneId)
            bonsplitController.selectTab(newTabId)
            applyTabSelection(tabId: newTabId, inPane: paneId)
        } else {
            preserveFocusAfterNonFocusSplit(
                preferredPanelId: previousFocusedPanelId,
                splitPanelId: panel.id,
                previousHostedView: previousHostedView
            )
        }
        return panel
    }

    /// With native Agent Chat on, restores a saved Agent Home web chat (the
    /// sidecar's `/s/t3-…` page) as a native chat for the same thread, so
    /// existing task workspaces switch over on the next launch.
    ///
    /// - Returns: The native chat's panel id, or nil when the snapshot isn't a T3 web chat.
    func restoreWebChatAsNativeAgentChat(_ snapshot: SessionPanelSnapshot, inPane paneId: PaneID) -> UUID? {
        guard CmuxFeatureFlags.shared.isNativeAgentChatEnabled,
              let string = snapshot.browser?.urlString,
              let url = URL(string: string),
              T3ChatLinks.isChatURL(url),
              let threadId = T3ChatLinks.linkedThreadId(in: url) ?? T3ChatLinks.threadId(fromChatURL: url),
              let panel = newNativeAgentChatSurface(inPane: paneId, threadId: threadId, focus: false)
        else { return nil }
        applySessionPanelMetadata(snapshot, toPanelId: panel.id)
        return panel.id
    }

    /// Connects native chats to the sidecar this window's config describes.
    private func makeNativeAgentChatTransport() -> any SidecarChatTransport {
        SidecarWebSocketTransport { @MainActor [weak self] in
            guard let tabManager = self?.owningTabManager,
                  let resolver = AppDelegate.shared?.nativeAgentChatEndpoints else { return nil }
            return await resolver.endpoint(tabManager: tabManager)
        }
    }
}
