import SwiftUI

/// A GitHub table: a bold header row and ruled rows, scrolling sideways when wide.
struct SidecarChatTableView: View {
    let header: [String]
    let rows: [[String]]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            Grid(alignment: .leading, horizontalSpacing: 0, verticalSpacing: 0) {
                GridRow {
                    ForEach(Array(header.enumerated()), id: \.offset) { _, cell in
                        cellText(cell).fontWeight(.semibold)
                    }
                }
                .background(.quaternary.opacity(0.5))
                ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                    Divider().gridCellUnsizedAxes(.horizontal)
                    GridRow {
                        ForEach(Array(row.enumerated()), id: \.offset) { _, cell in
                            cellText(cell)
                        }
                    }
                }
            }
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(.quaternary))
            .clipShape(RoundedRectangle(cornerRadius: 7))
        }
    }

    private func cellText(_ markdown: String) -> some View {
        Text(SidecarChatReplyText.attributed(markdown))
            .font(.system(size: 12.5))
            .textSelection(.enabled)
            .fixedSize(horizontal: false, vertical: true)
            .frame(minWidth: 40, maxWidth: 320, alignment: .leading)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
    }
}
