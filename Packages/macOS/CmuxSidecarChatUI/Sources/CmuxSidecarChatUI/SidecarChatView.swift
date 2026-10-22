import CmuxSidecarChat
import SwiftUI

/// A native Agent Chat pane: a session's transcript with its composer.
///
/// Draws a ``SidecarChatSession`` in the layout of the Agent Chat design: the
/// user's prompts on the right, each turn's work folded into one line, the
/// reply below it, and the composer docked at the bottom.
///
/// ```swift
/// SidecarChatView(session: panel.session)
/// ```
public struct SidecarChatView: View {
    private let session: SidecarChatSession
    @State private var draft = ""

    /// Creates the pane's view.
    ///
    /// - Parameter session: The session to draw; the view starts it if it isn't running.
    public init(session: SidecarChatSession) {
        self.session = session
    }

    public var body: some View {
        VStack(spacing: 0) {
            SidecarChatHeader(title: session.title, status: session.status)
            Divider().opacity(0.5)
            transcript
            SidecarChatBanner(connection: session.connection, notice: session.notice)
            SidecarChatComposer(
                draft: $draft,
                isRunning: session.status == .running,
                canSend: session.connection == .live,
                onSend: send,
                onStop: session.interrupt
            )
        }
        .onAppear { session.start() }
        .onKeyPress(.escape) {
            guard session.status == .running else { return .ignored }
            session.interrupt()
            return .handled
        }
    }

    private var transcript: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 22) {
                ForEach(session.turns) { turn in
                    SidecarChatTurnView(turn: turn)
                }
            }
            .frame(maxWidth: 680, alignment: .leading)
            .padding(.horizontal, 22)
            .padding(.vertical, 18)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.bottom)
        .overlay {
            if session.turns.isEmpty {
                Text(session.isLoaded
                    ? String(localized: "sidecarChat.empty", defaultValue: "No messages yet", bundle: .module)
                    : String(localized: "sidecarChat.loading", defaultValue: "Loading the thread from T3…", bundle: .module))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func send() {
        let prompt = draft
        Task {
            if await session.send(prompt) { draft = "" }
        }
    }
}
