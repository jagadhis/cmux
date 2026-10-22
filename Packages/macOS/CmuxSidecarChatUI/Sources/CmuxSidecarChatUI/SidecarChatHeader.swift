import CmuxSidecarChat
import SwiftUI

/// The pane's top bar: the chat's title and whether its agent is working.
struct SidecarChatHeader: View {
    let title: String
    let status: SessionStatus

    var body: some View {
        HStack(spacing: 10) {
            Text(title)
                .font(.system(size: 13, weight: .semibold))
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 8)
            if status == .running {
                Label {
                    Text(String(localized: "sidecarChat.status.working", defaultValue: "Working", bundle: .module))
                } icon: {
                    Circle().frame(width: 7, height: 7)
                }
                .font(.system(size: 11.5))
                .foregroundStyle(Color.accentColor)
                .padding(.horizontal, 9)
                .padding(.vertical, 3)
                .background(Color.accentColor.opacity(0.14), in: Capsule())
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
    }
}
