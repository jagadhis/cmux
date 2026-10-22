import CmuxSidecarChat
import SwiftUI

/// One list item: its bullet, number or checkbox, then its text, indented by depth.
struct SidecarChatListItemView: View {
    let item: ChatMarkdownBlock.ListItem

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            marker
                .frame(minWidth: 12, alignment: .trailing)
            Text(SidecarChatReplyText.attributed(item.text))
                .lineSpacing(2)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.leading, CGFloat(item.depth) * 18)
    }

    @ViewBuilder private var marker: some View {
        if let checked = item.checked {
            Image(systemName: checked ? "checkmark.square.fill" : "square")
                .font(.system(size: 11))
                .foregroundStyle(checked ? Color.accentColor : Color.secondary)
        } else if let number = item.number {
            Text("\(number).")
                .monospacedDigit()
                .foregroundStyle(.secondary)
        } else {
            Text(item.depth == 0 ? "•" : "◦")
                .foregroundStyle(.secondary)
        }
    }
}
