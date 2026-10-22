import CmuxSidecarChatUI
import SwiftUI

/// Top-level view for a ``NativeAgentChatPanel``: the native chat for the
/// panel's current thread, rebuilt when the pane moves to another thread.
struct NativeAgentChatPanelView: View {
    @ObservedObject var panel: NativeAgentChatPanel
    let isFocused: Bool
    let onRequestPanelFocus: () -> Void

    var body: some View {
        SidecarChatView(session: panel.session)
            .id(ObjectIdentifier(panel.session))
            .contentShape(Rectangle())
            .simultaneousGesture(TapGesture().onEnded {
                if !isFocused { onRequestPanelFocus() }
            })
    }
}
