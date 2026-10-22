import CmuxSidecarChat
import SwiftUI

/// One turn: the prompt, the folded work, any agent messages, and the reply.
struct SidecarChatTurnView: View {
    let turn: TranscriptTurn

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let prompt = turn.prompt, !prompt.text.isEmpty || !prompt.images.isEmpty {
                SidecarChatPromptBubble(prompt: prompt)
            }
            ForEach(turn.messages, id: \.id) { message in
                Text(String(localized: "sidecarChat.agentMessage", defaultValue: "Message from \(message.from)", bundle: .module))
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                Text(message.body)
                    .textSelection(.enabled)
            }
            if !turn.activity.isEmpty {
                SidecarChatActivityView(activity: turn.activity, done: turn.done)
            }
            if let reply = turn.reply, !reply.text.isEmpty {
                SidecarChatReplyText(markdown: reply.text)
            }
            if let footer = turn.footer, !footer.isEmpty {
                Text(footer)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.tertiary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
