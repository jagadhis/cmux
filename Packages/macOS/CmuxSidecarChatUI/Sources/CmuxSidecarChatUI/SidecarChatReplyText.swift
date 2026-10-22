import CmuxSidecarChat
import SwiftUI

/// The agent's reply, drawn block by block: headings, paragraphs, lists, code,
/// tables, quotes and dividers, with inline bold, code and links in each.
struct SidecarChatReplyText: View {
    let markdown: String
    private let parser = ChatMarkdownParser()

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(Array(parser.blocks(of: markdown).enumerated()), id: \.offset) { _, block in
                SidecarChatMarkdownBlockView(block: block)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Inline Markdown (bold, italics, code, links) as styled text, keeping line breaks.
    static func attributed(_ markdown: String) -> AttributedString {
        let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace, failurePolicy: .returnPartiallyParsedIfPossible)
        return (try? AttributedString(markdown: markdown, options: options)) ?? AttributedString(markdown)
    }
}
