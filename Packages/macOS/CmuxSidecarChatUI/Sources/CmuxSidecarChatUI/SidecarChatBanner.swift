import CmuxSidecarChat
import SwiftUI

/// A one-line notice above the composer: connection trouble, or a problem the sidecar reported.
struct SidecarChatBanner: View {
    let connection: SidecarChatSession.Connection
    let notice: SidecarChatNotice?

    var body: some View {
        if let text {
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
                .background(.quaternary.opacity(0.4))
        }
    }

    private var text: String? {
        switch connection {
        case .connecting:
            return String(localized: "sidecarChat.connection.connecting", defaultValue: "Connecting to Agent Chat…", bundle: .module)
        case .reconnecting:
            return String(localized: "sidecarChat.connection.reconnecting", defaultValue: "Connection lost. Reconnecting… Your draft stays here.", bundle: .module)
        case .unavailable:
            return String(localized: "sidecarChat.connection.unavailable", defaultValue: "Agent Chat isn't running. Retrying…", bundle: .module)
        case .sessionMissing:
            return String(localized: "sidecarChat.connection.sessionMissing", defaultValue: "This chat isn't available any more.", bundle: .module)
        case .live, .closed:
            break
        }
        switch notice {
        case .sendFailed:
            return String(localized: "sidecarChat.notice.sendFailed", defaultValue: "Couldn't send. Reconnecting…", bundle: .module)
        case .sidecar(let message):
            return message
        case nil:
            return nil
        }
    }
}
