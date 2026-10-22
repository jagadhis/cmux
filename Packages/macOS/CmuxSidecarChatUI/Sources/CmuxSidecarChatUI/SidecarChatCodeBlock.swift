import AppKit
import SwiftUI

/// A fenced code block: language and Copy in a header, the code below in a
/// monospaced, horizontally scrolling box. Long blocks show their first lines
/// until expanded, as the web chat does.
struct SidecarChatCodeBlock: View {
    /// Blocks longer than this many lines start collapsed.
    static let collapseThreshold = 40
    /// How many lines a collapsed block shows.
    static let collapsedLines = 20

    let language: String?
    let code: String
    @State private var copied = false
    @State private var expanded = false

    private var lines: [Substring] { code.split(separator: "\n", omittingEmptySubsequences: false) }

    var body: some View {
        let collapsible = lines.count > Self.collapseThreshold
        let shown = collapsible && !expanded ? lines.prefix(Self.collapsedLines).joined(separator: "\n") : code
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language ?? "")
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.tertiary)
                Spacer()
                Button(copied
                    ? String(localized: "sidecarChat.code.copied", defaultValue: "Copied", bundle: .module)
                    : String(localized: "sidecarChat.code.copy", defaultValue: "Copy", bundle: .module)) {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                    copied = true
                    Task { try? await Task.sleep(for: .seconds(1.2)); copied = false }
                }
                .buttonStyle(.plain)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            Divider().opacity(0.6)
            ScrollView(.horizontal, showsIndicators: false) {
                Text(shown)
                    .font(.system(size: 12, design: .monospaced))
                    .lineSpacing(2)
                    .textSelection(.enabled)
                    .fixedSize(horizontal: true, vertical: true)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
            }
            if collapsible {
                Divider().opacity(0.6)
                Button(expanded
                    ? String(localized: "sidecarChat.code.showLess", defaultValue: "Show less", bundle: .module)
                    : String(localized: "sidecarChat.code.showAll", defaultValue: "Show all \(lines.count) lines", bundle: .module)) {
                    expanded.toggle()
                }
                .buttonStyle(.plain)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
            }
        }
        .background(.black.opacity(0.18), in: RoundedRectangle(cornerRadius: 9))
        .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(.quaternary))
    }
}
