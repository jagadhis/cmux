import Foundation
import Testing
@testable import CmuxSidecarChat

@MainActor
struct SidecarChatSessionTests {
    private let sessionId = T3ChatSessionID(threadId: "thread:project:abc").description

    private func summary(status: SessionStatus = .idle, title: String = "Fix the leak", synced: Bool = true) -> SidecarSessionSummary {
        SidecarSessionSummary(id: sessionId, provider: "claude", title: title, status: status, mode: "transcript", source: "t3", t3Connection: nil, t3Synced: synced)
    }

    /// Lets the session's tasks run until `condition` holds or a second passes.
    private func settle(_ condition: () -> Bool) async {
        for _ in 0..<200 where !condition() {
            try? await Task.sleep(for: .milliseconds(5))
        }
    }

    @Test("Subscribes on connect and shows the history it gets back")
    func subscribesAndShowsHistory() async throws {
        let sidecar = FakeSidecar()
        let session = SidecarChatSession(sessionId: sessionId, transport: sidecar, publishInterval: .zero)
        session.start()
        let channel = await sidecar.channel(0)
        await channel.waitForSent(1)
        #expect(channel.sent == [.subscribe(sessionId: sessionId)])

        channel.push(.hello)
        channel.push(.history(sessionId: sessionId, session: summary(), events: [
            .user(text: "Why?", images: []), .delta(text: "Because"), .done(stats: "3s"),
        ]))
        await settle { session.isLoaded }
        #expect(session.connection == .live)
        #expect(session.title == "Fix the leak")
        #expect(session.turns.count == 1)
        #expect(session.turns.first?.reply?.text == "Because")
        #expect(session.turns.first?.footer == "3s")
        session.close()
    }

    @Test("Streams deltas into the open reply and ignores other sessions")
    func streamsDeltas() async throws {
        let sidecar = FakeSidecar()
        let session = SidecarChatSession(sessionId: sessionId, transport: sidecar, publishInterval: .milliseconds(1))
        session.start()
        let channel = await sidecar.channel(0)
        channel.push(.history(sessionId: sessionId, session: summary(status: .running), events: [.user(text: "Go", images: [])]))
        channel.push(.event(sessionId: sessionId, event: .delta(text: "Hel")))
        channel.push(.events(sessionId: sessionId, events: [.delta(text: "lo"), .toolStart(toolId: "t", name: "Bash", detail: "ls")]))
        channel.push(.event(sessionId: "someone-else", event: .delta(text: "nope")))
        await settle { session.turns.first?.activity.count == 1 }
        let turn = try #require(session.turns.first)
        #expect(turn.reply?.text == "Hello")
        #expect(turn.reply?.open == false)
        #expect(turn.done == false)

        channel.push(.sessionStatus(sessionId: sessionId, status: .idle))
        channel.push(.event(sessionId: sessionId, event: .toolEnd(toolId: "t", name: nil, detail: nil, ok: true)))
        await settle { session.turns.first?.done == true }
        #expect(session.status == .idle)
        #expect(session.turns.first?.done == true)
        session.close()
    }

    @Test("Reconnects after the connection drops and subscribes again")
    func reconnects() async throws {
        let sidecar = FakeSidecar()
        let session = SidecarChatSession(sessionId: sessionId, transport: sidecar, publishInterval: .zero, reconnectDelays: [.milliseconds(1)])
        session.start()
        let first = await sidecar.channel(0)
        first.push(.history(sessionId: sessionId, session: summary(), events: [.user(text: "One", images: [])]))
        await settle { session.connection == .live }
        first.drop()

        let second = await sidecar.channel(1)
        await second.waitForSent(1)
        #expect(second.sent == [.subscribe(sessionId: sessionId)])
        second.push(.history(sessionId: sessionId, session: summary(), events: [.user(text: "One", images: []), .user(text: "Two", images: [])]))
        await settle { session.turns.count == 2 }
        #expect(session.connection == .live)
        #expect(session.turns.map { $0.prompt?.text } == ["One", "Two"])
        session.close()
    }

    @Test("Sends prompts with a request id, and interrupts")
    func sendsAndInterrupts() async throws {
        let sidecar = FakeSidecar()
        let session = SidecarChatSession(sessionId: sessionId, transport: sidecar, publishInterval: .zero)
        #expect(await session.send("too early") == false)
        session.start()
        let channel = await sidecar.channel(0)
        channel.push(.history(sessionId: sessionId, session: summary(), events: []))
        await settle { session.connection == .live }

        #expect(await session.send("   ") == false)
        #expect(await session.send("  Ship it \n") == true)
        session.interrupt()
        await channel.waitForSent(3)
        guard case .send(let id, let requestId, let prompt) = channel.sent[1] else {
            Issue.record("expected a send, got \(channel.sent)")
            return
        }
        #expect(id == sessionId)
        #expect(prompt == "Ship it")
        #expect(!requestId.isEmpty)
        #expect(channel.sent[2] == .stop(sessionId: sessionId))
        session.close()
    }

    @Test("A session the sidecar doesn't know stops reconnecting")
    func missingSessionStops() async throws {
        let sidecar = FakeSidecar()
        let session = SidecarChatSession(sessionId: sessionId, transport: sidecar, publishInterval: .zero, reconnectDelays: [.milliseconds(1)])
        session.start()
        let channel = await sidecar.channel(0)
        channel.push(.noSession(sessionId: sessionId))
        await settle { session.connection == .sessionMissing }
        channel.drop()
        try await Task.sleep(for: .milliseconds(30))
        #expect(session.connection == .sessionMissing)
        #expect(sidecar.openCount == 1)
        session.close()
    }

    @Test("With no sidecar it reports unavailable and keeps trying")
    func unavailableSidecar() async throws {
        let sidecar = FakeSidecar()
        sidecar.unavailable = true
        let session = SidecarChatSession(sessionId: sessionId, transport: sidecar, publishInterval: .zero, reconnectDelays: [.milliseconds(1)])
        session.start()
        await settle { session.connection == .unavailable }
        #expect(session.connection == .unavailable)
        sidecar.unavailable = false
        let channel = await sidecar.channel(0)
        channel.push(.history(sessionId: sessionId, session: summary(), events: []))
        await settle { session.connection == .live }
        #expect(session.connection == .live)
        session.close()
    }

    @Test("An unsynced T3 thread with no events is still loading")
    func unsyncedThreadIsLoading() async throws {
        let sidecar = FakeSidecar()
        let session = SidecarChatSession(sessionId: sessionId, transport: sidecar, publishInterval: .zero)
        session.start()
        let channel = await sidecar.channel(0)
        channel.push(.history(sessionId: sessionId, session: summary(synced: false), events: []))
        await settle { session.connection == .live }
        #expect(session.isLoaded == false)
        channel.push(.event(sessionId: sessionId, event: .user(text: "Hi", images: [])))
        await settle { session.isLoaded }
        #expect(session.isLoaded)
        session.close()
    }
}
