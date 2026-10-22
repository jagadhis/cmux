import CmuxSidecarChat
import SwiftUI

/// One step inside a folded turn, with a mark for how a tool call went.
struct SidecarChatActivityRow: View {
    let label: String
    let block: TranscriptBlock

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 6) {
            mark
            Text(label)
                .font(.system(size: 12, design: .monospaced))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .textSelection(.enabled)
        }
    }

    @ViewBuilder private var mark: some View {
        switch block {
        case .tool(let call) where call.status == .running:
            ProgressView().controlSize(.mini)
        case .tool(let call) where call.status == .fail:
            Image(systemName: "xmark.circle.fill").foregroundStyle(.red).font(.system(size: 10))
        case .tool:
            Image(systemName: "checkmark").foregroundStyle(.green).font(.system(size: 9, weight: .bold))
        case .error:
            Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange).font(.system(size: 10))
        default:
            Image(systemName: "circle.fill").foregroundStyle(.tertiary).font(.system(size: 4))
        }
    }
}
