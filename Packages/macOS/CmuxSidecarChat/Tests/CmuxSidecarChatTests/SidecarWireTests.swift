import Foundation
import Testing
@testable import CmuxSidecarChat

struct SidecarWireTests {
    @Test("Decodes the sidecar's messages and skips unknown kinds")
    func decodesServerMessages() throws {
        let history = try SidecarServerMessage(json: #"""
        {"kind":"history","sessionId":"t3-x","session":{"id":"t3-x","provider":"claude","cwd":"/","title":"T","status":"running","source":"t3","t3Synced":true,"capabilities":{}},
         "events":[{"kind":"user","text":"hi"},{"kind":"routing","phase":"started"},{"kind":"plan","entries":[{"text":"a","status":"blocked"}]}]}
        """#)
        guard case .history(let id, let summary, let events) = history else { Issue.record("not a history"); return }
        #expect(id == "t3-x")
        #expect(summary.status == .running)
        #expect(summary.t3Synced == true)
        #expect(events == [.user(text: "hi", images: []), .ignored(kind: "routing"), .plan(entries: [.init(text: "a", status: .unknown)])])

        #expect(try SidecarServerMessage(json: #"{"kind":"event","sessionId":"s","evt":{"kind":"delta","text":"x"}}"#) == .event(sessionId: "s", event: .delta(text: "x")))
        #expect(try SidecarServerMessage(json: #"{"kind":"session-status","sessionId":"s","status":"idle"}"#) == .sessionStatus(sessionId: "s", status: .idle))
        #expect(try SidecarServerMessage(json: #"{"kind":"theme","theme":{},"vars":{}}"#) == .ignored(kind: "theme"))
        #expect(throws: (any Error).self) { try SidecarServerMessage(json: "not json") }
    }

    @Test("Encodes the ops the sidecar reads")
    func encodesClientMessages() throws {
        let object = try JSONSerialization.jsonObject(with: Data(SidecarClientMessage.send(sessionId: "s", requestId: "r", prompt: "hé \"quoted\"").json().utf8)) as? [String: String]
        #expect(object == ["op": "send", "sessionId": "s", "requestId": "r", "prompt": "hé \"quoted\""])
        #expect(SidecarClientMessage.subscribe(sessionId: "s").json() == #"{"op":"subscribe","sessionId":"s"}"#)
    }

    @Test("T3 session ids round-trip and match the sidecar's base64url")
    func t3SessionIds() {
        // Buffer.from("thread:project:a%2Fb", "utf8").toString("base64url") in the sidecar.
        let id = T3ChatSessionID(threadId: "thread:project:a%2Fb")
        #expect(id.description == "t3-dGhyZWFkOnByb2plY3Q6YSUyRmI")
        #expect(T3ChatSessionID(sessionId: id.description)?.threadId == "thread:project:a%2Fb")
        #expect(T3ChatSessionID(sessionId: "t-abc") == nil)
        let tricky = T3ChatSessionID(threadId: "??>>")
        #expect(!tricky.description.contains("+") && !tricky.description.contains("/") && !tricky.description.contains("="))
        #expect(T3ChatSessionID(sessionId: tricky.description)?.threadId == "??>>")
    }

    @Test("Builds the WebSocket and media URLs below the token")
    func endpointURLs() throws {
        let endpoint = SidecarEndpoint(baseURL: try #require(URL(string: "http://127.0.0.1:60153/tok")))
        #expect(endpoint.webSocketURL.absoluteString == "ws://127.0.0.1:60153/tok/ws")
        #expect(endpoint.resolve("/api/t3/attachments/a1")?.absoluteString == "http://127.0.0.1:60153/tok/api/t3/attachments/a1")
        let secure = SidecarEndpoint(baseURL: try #require(URL(string: "https://mac.tail.ts.net/tok/")))
        #expect(secure.webSocketURL.absoluteString == "wss://mac.tail.ts.net/tok/ws")
    }

    @Test("Activity wording covers each kind of row")
    func activityWording() {
        let describer = TurnActivityDescriber()
        #expect(describer.rowLabel(for: .tool(ToolCall(toolId: "1", name: "Bash", detail: "swift test", status: .ok))) == "Ran swift test")
        #expect(describer.rowLabel(for: .tool(ToolCall(toolId: "2", name: "Read", detail: "Package.swift", status: .ok))) == "Read Package.swift")
        #expect(describer.rowLabel(for: .tool(ToolCall(toolId: "3", name: "mcp__github__merge", status: .ok))) == "Used mcp__github__merge")
        #expect(describer.rowLabel(for: .thinking(text: "…", open: false)) == "Reasoned")
        #expect(describer.summary(of: []) == "No activity")
        #expect(describer.summary(of: [.status(text: "x"), .plan(entries: [])]) == "Processed 2 events")
    }
}
