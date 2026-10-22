import Foundation
import Testing
@testable import CmuxSidecarChatUI

struct SidecarChatReplyTextTests {
    @Test("Inline Markdown renders and line breaks survive")
    func inlineMarkdown() {
        let text = SidecarChatReplyText.attributed("Run **swift test** in `Packages`\nthen [open](https://cmux.com) it")
        #expect(String(text.characters) == "Run swift test in Packages\nthen open it")
        let bold = text.runs.first { $0.inlinePresentationIntent?.contains(.stronglyEmphasized) == true }
        #expect(bold.map { String(text[$0.range].characters) } == "swift test")
        let code = text.runs.first { $0.inlinePresentationIntent?.contains(.code) == true }
        #expect(code.map { String(text[$0.range].characters) } == "Packages")
        #expect(text.runs.contains { $0.link?.absoluteString == "https://cmux.com" })
    }

    @Test("Unbalanced Markdown still shows its text")
    func unbalancedMarkdown() {
        let text = SidecarChatReplyText.attributed("half **open and `tick")
        #expect(String(text.characters).contains("open and"))
    }
}
