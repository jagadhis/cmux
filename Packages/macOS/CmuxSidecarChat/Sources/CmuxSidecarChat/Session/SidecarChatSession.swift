import Foundation
import Observation

/// One chat session as a native chat pane shows it: its turns, status and connection.
///
/// Subscribes to a sidecar session through a ``SidecarChatTransport``, folds its
/// history and events with ``TranscriptFold``, and publishes ``turns`` at most
/// once per ``publishInterval`` while text streams, so a reply arriving as many
/// small deltas re-renders a few dozen times a second rather than once per delta.
/// Reconnects with backoff when the connection drops, and re-subscribes, which
/// brings the whole history again.
///
/// ```swift
/// let session = SidecarChatSession(
///     sessionId: T3ChatSessionID(threadId: threadId).description,
///     transport: SidecarWebSocketTransport { await sidecarEndpoint() }
/// )
/// session.start()
/// ```
@MainActor
@Observable
public final class SidecarChatSession {
    /// Where the session's connection to the sidecar stands.
    public enum Connection: Hashable, Sendable {
        /// Connecting for the first time.
        case connecting
        /// Connected and subscribed.
        case live
        /// The connection dropped; trying again.
        case reconnecting
        /// There is no sidecar to connect to (Agent Chat off or not reachable); trying again.
        case unavailable
        /// The sidecar doesn't know the session.
        case sessionMissing
        /// ``close()`` was called.
        case closed
    }

    /// The sidecar's id for the session, such as a ``T3ChatSessionID``.
    public let sessionId: String
    /// The session's title, from the sidecar once it sends one.
    public private(set) var title: String
    /// Whether the agent is working.
    public private(set) var status: SessionStatus = .idle
    /// The transcript, grouped into turns, oldest first.
    public private(set) var turns: [TranscriptTurn] = []
    /// Where the connection stands.
    public private(set) var connection: Connection = .connecting
    /// Whether the history has arrived and, for a T3 thread, been read from T3.
    /// Before that an empty transcript means "loading", not "no messages".
    public private(set) var isLoaded = false
    /// A problem to show above the composer, such as T3 not running or a failed send; nil when none.
    public private(set) var notice: SidecarChatNotice?

    /// The longest a streamed change waits before the transcript re-renders.
    @ObservationIgnored public let publishInterval: Duration

    @ObservationIgnored private let transport: any SidecarChatTransport
    @ObservationIgnored private var fold = TranscriptFold()
    @ObservationIgnored private let grouping = TranscriptTurnGrouping()
    @ObservationIgnored private var channel: (any SidecarChatChannel)?
    @ObservationIgnored private var runTask: Task<Void, Never>?
    @ObservationIgnored private var publishTask: Task<Void, Never>?
    @ObservationIgnored private let reconnectDelays: [Duration]

    /// Creates a session; nothing connects until ``start()``.
    ///
    /// - Parameters:
    ///   - sessionId: The sidecar's id for the session.
    ///   - title: A title to show until the sidecar sends one.
    ///   - transport: Opens connections to the sidecar.
    ///   - publishInterval: The longest a streamed change waits before ``turns``
    ///     updates. Defaults to 1/30 s, smooth for streaming text at a fraction
    ///     of the per-delta cost.
    ///   - reconnectDelays: Waits between reconnect attempts, the last repeating.
    ///     Defaults to 0.8 s doubling to 5 s; the page retries every 0.8 s.
    public init(
        sessionId: String,
        title: String = "",
        transport: any SidecarChatTransport,
        publishInterval: Duration = .milliseconds(33),
        reconnectDelays: [Duration] = [.milliseconds(800), .milliseconds(1600), .milliseconds(3200), .seconds(5)]
    ) {
        self.sessionId = sessionId
        self.title = title
        self.transport = transport
        self.publishInterval = publishInterval
        self.reconnectDelays = reconnectDelays.isEmpty ? [.seconds(1)] : reconnectDelays
    }

    /// Connects and keeps the session connected until ``close()``. Calling it again does nothing.
    public func start() {
        guard runTask == nil, connection != .closed else { return }
        runTask = Task { [weak self] in await self?.run() }
    }

    /// Disconnects for good.
    public func close() {
        connection = .closed
        runTask?.cancel()
        runTask = nil
        publishTask?.cancel()
        publishTask = nil
        let channel = channel
        self.channel = nil
        Task { await channel?.close() }
    }

    /// Sends the user's prompt to the agent.
    ///
    /// - Parameter prompt: The prompt; surrounding whitespace is trimmed.
    /// - Returns: Whether it was handed to the sidecar. The prompt shows in the
    ///   transcript when the sidecar echoes it as a `user` event.
    @discardableResult
    public func send(_ prompt: String) async -> Bool {
        let text = prompt.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, let channel, connection == .live else { return false }
        do {
            try await channel.send(.send(sessionId: sessionId, requestId: UUID().uuidString, prompt: text))
            notice = nil
            return true
        } catch {
            notice = .sendFailed
            return false
        }
    }

    /// Interrupts the agent's current turn.
    public func interrupt() {
        guard let channel else { return }
        Task { [sessionId] in try? await channel.send(.stop(sessionId: sessionId)) }
    }

    // MARK: - Connection

    private func run() async {
        var attempt = 0
        while !Task.isCancelled, connection != .closed {
            do {
                let channel = try await transport.open()
                guard !Task.isCancelled, connection != .closed else { await channel.close(); return }
                self.channel = channel
                try await channel.send(.subscribe(sessionId: sessionId))
                for try await message in channel.messages {
                    if handle(message) { attempt = 0 }
                }
            } catch SidecarChatError.sidecarUnavailable {
                if connection != .closed { connection = .unavailable }
            } catch {
                // The connection failed; the loop reconnects below.
            }
            channel = nil
            guard !Task.isCancelled, connection != .closed, connection != .sessionMissing else { return }
            if connection != .unavailable { connection = .reconnecting }
            let delay = reconnectDelays[min(attempt, reconnectDelays.count - 1)]
            attempt += 1
            try? await Task.sleep(for: delay)
        }
    }

    /// Applies one sidecar message.
    ///
    /// - Returns: Whether the message belonged to this session, which counts as a healthy connection.
    @discardableResult
    func handle(_ message: SidecarServerMessage) -> Bool {
        switch message {
        case .history(let id, let session, let events) where id == sessionId:
            fold.replaceHistory(events)
            status = session.status
            if !session.title.isEmpty { title = session.title }
            notice = session.t3Connection.map(SidecarChatNotice.sidecar)
            isLoaded = session.source != "t3" || session.t3Synced == true || !events.isEmpty
            connection = .live
            publishNow()
            return true
        case .event(let id, let event) where id == sessionId:
            fold.apply(event)
            if !isLoaded { isLoaded = true }
            schedulePublish()
            return true
        case .events(let id, let events) where id == sessionId:
            for event in events { fold.apply(event) }
            if !isLoaded { isLoaded = true }
            schedulePublish()
            return true
        case .sessionStatus(let id, let newStatus) where id == sessionId:
            status = newStatus
            // A turn's "done" depends on the status, so regroup with it.
            schedulePublish()
            return true
        case .sessionTitle(let id, let newTitle) where id == sessionId:
            title = newTitle
            return true
        case .noSession(let id) where id == sessionId:
            connection = .sessionMissing
            isLoaded = true
            return true
        case .error(_, let text):
            notice = .sidecar(text)
            return false
        default:
            return false
        }
    }

    // MARK: - Publishing

    private func schedulePublish() {
        guard publishTask == nil else { return }
        let interval = publishInterval
        publishTask = Task { [weak self] in
            try? await Task.sleep(for: interval)
            guard !Task.isCancelled else { return }
            self?.publishNow()
        }
    }

    /// Regroups the fold into ``turns`` now, cancelling any scheduled publish.
    func publishNow() {
        publishTask?.cancel()
        publishTask = nil
        turns = grouping.turns(of: fold.blocks, status: status)
    }
}
