import Testing
@testable import CmuxSidecarChat

struct ChatMarkdownParserTests {
    private let parser = ChatMarkdownParser()

    @Test("Headings, paragraphs and dividers")
    func headingsAndParagraphs() {
        let blocks = parser.blocks(of: "### What's in it\nFirst line\nsecond line\n\n---\n\n#not a heading\n## Closed ##")
        #expect(blocks == [
            .heading(level: 3, text: "What's in it"),
            .paragraph("First line\nsecond line"),
            .rule,
            .paragraph("#not a heading"),
            .heading(level: 2, text: "Closed"),
        ])
    }

    @Test("Bulleted, numbered, nested and task lists, with continuation lines")
    func lists() {
        let blocks = parser.blocks(of: """
        - **CmuxSidecarChat:** connects
          and reconnects.
        - App changes:
          - A new pane type
          - A flag
        1. First
        2) Second
        - [ ] todo
        - [x] done
        """)
        #expect(blocks == [.list([
            .init(text: "**CmuxSidecarChat:** connects\nand reconnects."),
            .init(text: "App changes:"),
            .init(text: "A new pane type", depth: 1),
            .init(text: "A flag", depth: 1),
            .init(text: "First", number: 1),
            .init(text: "Second", number: 2),
            .init(text: "todo", checked: false),
            .init(text: "done", checked: true),
        ])])
    }

    @Test("Fenced code keeps its text and language, and is open while it streams")
    func code() {
        #expect(parser.blocks(of: "Run:\n```bash title=\"x\"\ndefaults write a b\n  -bool true\n```\nDone") == [
            .paragraph("Run:"),
            .code(language: "bash", text: "defaults write a b\n  -bool true", closed: true),
            .paragraph("Done"),
        ])
        #expect(parser.blocks(of: "```swift\nlet x = 1\n# not a heading") == [
            .code(language: "swift", text: "let x = 1\n# not a heading", closed: false),
        ])
        #expect(parser.blocks(of: "~~~\nplain\n~~~") == [.code(language: nil, text: "plain", closed: true)])
    }

    @Test("GitHub tables, with pipes inside code and short rows padded")
    func tables() {
        let blocks = parser.blocks(of: """
        | | Web chat | Native chat |
        |---|:---:|---:|
        | 1 chat | 118 MB | 95 MB |
        | pipe | `a|b` | x \\| y |
        | short |
        After
        """)
        #expect(blocks == [
            .table(header: ["", "Web chat", "Native chat"], rows: [
                ["1 chat", "118 MB", "95 MB"],
                ["pipe", "`a|b`", "x | y"],
                ["short", "", ""],
            ]),
            .paragraph("After"),
        ])
    }

    @Test("A table without its separator yet is a paragraph")
    func halfTypedTable() {
        #expect(parser.blocks(of: "| a | b |") == [.paragraph("| a | b |")])
    }

    @Test("Quotes join their lines")
    func quotes() {
        #expect(parser.blocks(of: "> [!NOTE]\n> Keep this\nNext") == [.quote("[!NOTE]\nKeep this"), .paragraph("Next")])
    }

    @Test("Blank and empty replies have no blocks")
    func empty() {
        #expect(parser.blocks(of: "").isEmpty)
        #expect(parser.blocks(of: "\n  \n\t\n").isEmpty)
    }
}
