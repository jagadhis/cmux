/// One block of an agent's Markdown reply, as the native chat draws it.
///
/// Inline syntax (bold, code, links) stays in the strings and is styled by the
/// view; ``ChatMarkdownParser`` only finds the block structure.
public enum ChatMarkdownBlock: Hashable, Sendable {
    /// One item of a list.
    public struct ListItem: Hashable, Sendable {
        /// The item's Markdown, continuation lines joined with newlines.
        public var text: String
        /// How deeply the item is nested, from 0.
        public var depth: Int
        /// The item's number in an ordered list; nil in a bulleted one.
        public var number: Int?
        /// Whether a task-list item is checked; nil when the item isn't a task.
        public var checked: Bool?

        /// Creates a list item.
        ///
        /// - Parameters:
        ///   - text: The item's Markdown.
        ///   - depth: How deeply the item is nested, from 0.
        ///   - number: The item's number in an ordered list, or nil.
        ///   - checked: Whether a task item is checked, or nil for a plain item.
        public init(text: String, depth: Int = 0, number: Int? = nil, checked: Bool? = nil) {
            self.text = text
            self.depth = depth
            self.number = number
            self.checked = checked
        }
    }

    /// A `#` heading; `level` runs from 1 to 6.
    case heading(level: Int, text: String)
    /// A paragraph; single line breaks inside it are kept, as the page keeps them.
    case paragraph(String)
    /// A run of list items, bulleted or numbered, possibly nested.
    case list([ListItem])
    /// A fenced code block; `closed` is false while the reply is still streaming it.
    case code(language: String?, text: String, closed: Bool)
    /// A GitHub table: header cells, then rows of cells, as Markdown.
    case table(header: [String], rows: [[String]])
    /// A `>` quote, its lines joined with newlines.
    case quote(String)
    /// A `---` divider.
    case rule
}
