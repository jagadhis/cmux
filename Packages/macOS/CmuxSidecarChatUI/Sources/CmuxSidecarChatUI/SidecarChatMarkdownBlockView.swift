import CmuxSidecarChat
import SwiftUI

/// One block of a reply.
struct SidecarChatMarkdownBlockView: View {
    let block: ChatMarkdownBlock

    var body: some View {
        switch block {
        case .heading(let level, let text):
            Text(SidecarChatReplyText.attributed(text))
                .font(.system(size: level == 1 ? 17 : level == 2 ? 15.5 : 14, weight: .semibold))
                .padding(.top, level <= 2 ? 6 : 3)
                .textSelection(.enabled)
        case .paragraph(let text):
            Text(SidecarChatReplyText.attributed(text))
                .lineSpacing(2)
                .textSelection(.enabled)
                .fixedSize(horizontal: false, vertical: true)
        case .list(let items):
            VStack(alignment: .leading, spacing: 3) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    SidecarChatListItemView(item: item)
                }
            }
        case .code(let language, let text, _):
            SidecarChatCodeBlock(language: language, code: text)
        case .table(let header, let rows):
            SidecarChatTableView(header: header, rows: rows)
        case .quote(let text):
            HStack(alignment: .top, spacing: 10) {
                RoundedRectangle(cornerRadius: 1.5).fill(.quaternary).frame(width: 3)
                Text(SidecarChatReplyText.attributed(text))
                    .foregroundStyle(.secondary)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: false, vertical: true)
            }
        case .rule:
            Divider().padding(.vertical, 4)
        }
    }
}
