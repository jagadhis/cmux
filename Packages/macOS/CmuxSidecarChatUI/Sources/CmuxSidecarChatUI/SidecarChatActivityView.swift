import CmuxSidecarChat
import SwiftUI

/// A turn's work folded into one line: the summary once the turn is done, or
/// the step in progress while it runs. Clicking it shows every step.
struct SidecarChatActivityView: View {
    let activity: [TranscriptBlock]
    let done: Bool
    @State private var expanded = false
    private let describer = TurnActivityDescriber()

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button {
                withAnimation(.easeOut(duration: 0.18)) { expanded.toggle() }
            } label: {
                HStack(spacing: 7) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 9, weight: .semibold))
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                    if !done {
                        ProgressView().controlSize(.mini)
                    }
                    Text(done ? describer.summary(of: activity) : describer.rowLabel(for: activity[activity.count - 1]))
                        .lineLimit(1)
                        .truncationMode(.middle)
                }
                .font(.system(size: 12.5))
                .foregroundStyle(.secondary)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(Array(activity.enumerated()), id: \.offset) { _, block in
                        SidecarChatActivityRow(label: describer.rowLabel(for: block), block: block)
                    }
                }
                .padding(.leading, 16)
                .overlay(alignment: .leading) { Divider().padding(.leading, 4) }
            }
        }
    }
}
