import SwiftUI

/// The reply box docked at the bottom: Return sends, Shift-Return adds a line,
/// and the button stops the agent while it works.
struct SidecarChatComposer: View {
    @Binding var draft: String
    let isRunning: Bool
    let canSend: Bool
    let onSend: () -> Void
    let onStop: () -> Void
    @FocusState private var focused: Bool

    var body: some View {
        VStack(spacing: 6) {
            HStack(alignment: .bottom, spacing: 8) {
                TextField(String(localized: "sidecarChat.composer.placeholder", defaultValue: "Reply…", bundle: .module), text: $draft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .lineLimit(1...8)
                    .focused($focused)
                    .onKeyPress(.return, phases: .down) { press in
                        guard !press.modifiers.contains(.shift) else { return .ignored }
                        if canSend, !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { onSend() }
                        return .handled
                    }
                if isRunning {
                    Button(action: onStop) {
                        Image(systemName: "stop.fill").font(.system(size: 10, weight: .bold)).frame(width: 26, height: 26)
                    }
                    .buttonStyle(.borderless)
                    .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))
                    .help(String(localized: "sidecarChat.composer.stop", defaultValue: "Stop", bundle: .module))
                }
                Button(action: onSend) {
                    Image(systemName: "arrow.up").font(.system(size: 12, weight: .bold)).frame(width: 26, height: 26)
                }
                .buttonStyle(.borderless)
                .foregroundStyle(.white)
                .background(Color.accentColor.opacity(canSend ? 1 : 0.4), in: RoundedRectangle(cornerRadius: 8))
                .disabled(!canSend || draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .help(String(localized: "sidecarChat.composer.send", defaultValue: "Send", bundle: .module))
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 12).fill(.background))
            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(focused ? Color.accentColor.opacity(0.5) : Color.secondary.opacity(0.2)))
            Text(String(localized: "sidecarChat.composer.hint", defaultValue: "⏎ send · ⇧⏎ newline · esc stop", bundle: .module))
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .frame(maxWidth: 680)
        .padding(.horizontal, 22)
        .padding(.top, 10)
        .padding(.bottom, 12)
        .frame(maxWidth: .infinity)
        .onAppear { focused = true }
    }
}
