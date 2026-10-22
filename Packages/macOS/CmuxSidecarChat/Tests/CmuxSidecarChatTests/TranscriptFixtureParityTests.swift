import Foundation
import Testing
@testable import CmuxSidecarChat

/// Folds the transcript fixtures the agent-chat page's own test writes
/// (`agent-chat/test/transcript-fixtures.test.ts`) and checks the native fold,
/// grouping and activity wording against what the page produced.
struct TranscriptFixtureParityTests {
    private static let fixtureDirectory = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent() // CmuxSidecarChatTests
        .deletingLastPathComponent() // Tests
        .deletingLastPathComponent() // CmuxSidecarChat
        .deletingLastPathComponent() // macOS
        .deletingLastPathComponent() // Packages
        .deletingLastPathComponent() // repository root
        .appendingPathComponent("agent-chat/test/fixtures/transcript")

    static let fixtureNames: [String] = {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: fixtureDirectory.path)) ?? []
        return names.filter { $0.hasSuffix(".events.json") }.map { String($0.dropLast(".events.json".count)) }.sorted()
    }()

    private struct Fixture: Decodable {
        var status: SessionStatus?
        var events: [AgentEvent]
    }

    @Test("The fixtures are present")
    func fixturesArePresent() {
        #expect(Self.fixtureNames.count >= 4, "no fixtures in \(Self.fixtureDirectory.path)")
    }

    @Test("Native fold and grouping match the page's", arguments: fixtureNames)
    func matchesPage(_ name: String) throws {
        let eventsData = try Data(contentsOf: Self.fixtureDirectory.appendingPathComponent("\(name).events.json"))
        let expectedData = try Data(contentsOf: Self.fixtureDirectory.appendingPathComponent("\(name).expected.json"))
        let fixture = try JSONDecoder().decode(Fixture.self, from: eventsData)

        var fold = TranscriptFold()
        for event in fixture.events { fold.apply(event) }
        let turns = TranscriptTurnGrouping().turns(of: fold.blocks, status: fixture.status)

        let expected = try #require(try JSONSerialization.jsonObject(with: expectedData) as? [String: Any])
        let actualBlocks = try JSONSerialization.jsonObject(with: JSONEncoder().encode(fold.blocks))
        #expect(try Self.canonical(actualBlocks) == Self.canonical(expected["blocks"] as Any), "blocks differ in \(name)")

        let expectedTurns = try #require(expected["turns"] as? [Any])
        #expect(turns.count == expectedTurns.count, "turn count differs in \(name)")
        for (turn, expectedTurn) in zip(turns, expectedTurns) {
            #expect(try Self.canonical(Self.pageShape(turn)) == Self.canonical(expectedTurn), "turn \(turn.id) differs in \(name)")
        }
    }

    @Test("Folding a history at once equals folding it event by event")
    func historyEqualsIncremental() throws {
        for name in Self.fixtureNames {
            let data = try Data(contentsOf: Self.fixtureDirectory.appendingPathComponent("\(name).events.json"))
            let fixture = try JSONDecoder().decode(Fixture.self, from: data)
            var incremental = TranscriptFold()
            for event in fixture.events { incremental.apply(event) }
            var history = TranscriptFold()
            history.apply(.user(text: "stale", images: []))
            history.replaceHistory(fixture.events)
            #expect(history == incremental, "\(name)")
        }
    }

    /// A turn as the page's test writes it: `TurnGroup` plus its summary and row labels.
    private static func pageShape(_ turn: TranscriptTurn) throws -> [String: Any] {
        let describer = TurnActivityDescriber()
        var shape: [String: Any] = [
            "id": turn.id,
            "done": turn.done,
            "activity": try JSONSerialization.jsonObject(with: JSONEncoder().encode(turn.activity)),
            "summary": describer.summary(of: turn.activity),
            "rows": turn.activity.map(describer.rowLabel(for:)),
        ]
        if let prompt = turn.prompt {
            shape["user"] = try blockJSON(.user(text: prompt.text, images: prompt.images))
        }
        if !turn.messages.isEmpty {
            shape["messages"] = try turn.messages.map { try blockJSON(.message(id: $0.id, from: $0.from, body: $0.body)) }
        }
        if !turn.artifacts.isEmpty {
            shape["artifacts"] = try turn.artifacts.map { try blockJSON(.html(artifact: $0)) }
        }
        if let reply = turn.reply {
            shape["assistant"] = try blockJSON(.assistant(text: reply.text, open: reply.open))
        }
        if let footer = turn.footer {
            shape["footer"] = try blockJSON(.footer(text: footer))
        }
        return shape
    }

    private static func blockJSON(_ block: TranscriptBlock) throws -> Any {
        try JSONSerialization.jsonObject(with: JSONEncoder().encode(block))
    }

    private static func canonical(_ value: Any) throws -> String {
        let data = try JSONSerialization.data(withJSONObject: value, options: [.sortedKeys, .prettyPrinted, .fragmentsAllowed])
        return String(decoding: data, as: UTF8.self)
    }
}
