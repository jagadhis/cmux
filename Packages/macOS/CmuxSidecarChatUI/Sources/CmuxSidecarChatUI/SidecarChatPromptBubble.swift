import CmuxSidecarChat
import SwiftUI

/// The user's prompt, on the right in a soft bubble.
struct SidecarChatPromptBubble: View {
    let prompt: TranscriptTurn.Prompt

    var body: some View {
        HStack {
            Spacer(minLength: 60)
            VStack(alignment: .trailing, spacing: 4) {
                if !prompt.images.isEmpty {
                    Label(prompt.images.map(\.name).joined(separator: ", "), systemImage: "photo")
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                }
                if !prompt.text.isEmpty {
                    Text(prompt.text)
                        .textSelection(.enabled)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.quaternary.opacity(0.6), in: UnevenRoundedRectangle(
                topLeadingRadius: 12, bottomLeadingRadius: 12, bottomTrailingRadius: 4, topTrailingRadius: 12
            ))
        }
    }
}
