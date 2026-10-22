import Foundation
@testable import CmuxSidecarChat

/// A scripted sidecar: each ``open()`` hands out a new ``FakeChannel`` the test drives.
final class FakeSidecar: SidecarChatTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var opened: [FakeChannel] = []
    private var waiters: [(Int, CheckedContinuation<FakeChannel, Never>)] = []
    var unavailable = false

    func open() async throws -> any SidecarChatChannel {
        let channel: FakeChannel = try lock.withLock {
            if unavailable { throw SidecarChatError.sidecarUnavailable }
            let channel = FakeChannel()
            opened.append(channel)
            let ready = waiters.filter { $0.0 == opened.count - 1 }
            waiters.removeAll { $0.0 == opened.count - 1 }
            for (_, waiter) in ready { waiter.resume(returning: channel) }
            return channel
        }
        return channel
    }

    /// Waits for the `index`th connection, counting from 0.
    func channel(_ index: Int) async -> FakeChannel {
        await withCheckedContinuation { continuation in
            lock.withLock {
                if index < opened.count { continuation.resume(returning: opened[index]) }
                else { waiters.append((index, continuation)) }
            }
        }
    }

    var openCount: Int { lock.withLock { opened.count } }
}

/// One scripted connection: the test pushes the sidecar's messages and reads what the session sent.
final class FakeChannel: SidecarChatChannel, @unchecked Sendable {
    let messages: AsyncThrowingStream<SidecarServerMessage, any Error>
    private let continuation: AsyncThrowingStream<SidecarServerMessage, any Error>.Continuation
    private let lock = NSLock()
    private var sentMessages: [SidecarClientMessage] = []
    private var sendWaiters: [(Int, CheckedContinuation<Void, Never>)] = []

    init() {
        (messages, continuation) = AsyncThrowingStream.makeStream()
    }

    func send(_ message: SidecarClientMessage) async throws {
        lock.withLock {
            sentMessages.append(message)
            let ready = sendWaiters.filter { $0.0 <= sentMessages.count }
            sendWaiters.removeAll { $0.0 <= sentMessages.count }
            for (_, waiter) in ready { waiter.resume() }
        }
    }

    func close() async { continuation.finish() }

    func push(_ message: SidecarServerMessage) { continuation.yield(message) }
    func drop() { continuation.finish(throwing: URLError(.networkConnectionLost)) }

    var sent: [SidecarClientMessage] { lock.withLock { sentMessages } }

    /// Waits until the session has sent at least `count` messages.
    func waitForSent(_ count: Int) async {
        await withCheckedContinuation { continuation in
            lock.withLock {
                if sentMessages.count >= count { continuation.resume() }
                else { sendWaiters.append((count, continuation)) }
            }
        }
    }
}
