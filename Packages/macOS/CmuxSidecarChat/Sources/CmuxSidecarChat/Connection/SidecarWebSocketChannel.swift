import Foundation

/// One `URLSessionWebSocketTask` to the sidecar, decoding its frames off the main thread.
actor SidecarWebSocketChannel: SidecarChatChannel {
    /// A history carries up to 5,000 events in one frame, far past the 1 MB default.
    private static let maximumMessageSize = 64 * 1024 * 1024
    /// How often to ping, so a sidecar that died without closing the socket is noticed.
    private static let pingInterval: Duration = .seconds(20)

    nonisolated let messages: AsyncThrowingStream<SidecarServerMessage, any Error>
    private let continuation: AsyncThrowingStream<SidecarServerMessage, any Error>.Continuation
    private let task: URLSessionWebSocketTask
    private var receiveLoop: Task<Void, Never>?
    private var pingLoop: Task<Void, Never>?

    init(task: URLSessionWebSocketTask) {
        (messages, continuation) = AsyncThrowingStream.makeStream()
        task.maximumMessageSize = Self.maximumMessageSize
        self.task = task
    }

    func start() {
        task.resume()
        receiveLoop = Task { [task, continuation] in
            do {
                while !Task.isCancelled {
                    let text: String
                    switch try await task.receive() {
                    case .string(let string): text = string
                    case .data(let data): text = String(decoding: data, as: UTF8.self)
                    @unknown default: continue
                    }
                    // A frame this client can't read is skipped, not fatal.
                    if let message = try? SidecarServerMessage(json: text) { continuation.yield(message) }
                }
                continuation.finish()
            } catch {
                continuation.finish(throwing: error)
            }
        }
        pingLoop = Task { [weak self, task] in
            while !Task.isCancelled {
                try? await Task.sleep(for: Self.pingInterval)
                guard !Task.isCancelled else { return }
                let alive = await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in
                    task.sendPing { error in done.resume(returning: error == nil) }
                }
                if !alive { await self?.close(); return }
            }
        }
    }

    func send(_ message: SidecarClientMessage) async throws {
        try await task.send(.string(message.json()))
    }

    func close() {
        receiveLoop?.cancel()
        pingLoop?.cancel()
        task.cancel(with: .normalClosure, reason: nil)
        continuation.finish()
    }
}
