/// A page an agent published with T3's `html_render`, shown above its reply.
///
/// Field names follow T3's `HtmlRenderReference` and the sidecar's `HtmlArtifact`.
public struct HtmlArtifact: Codable, Hashable, Sendable {
    /// T3's id for the page.
    public var id: String
    /// The page, as a path on the sidecar below its token prefix.
    public var url: String
    /// The page's title.
    public var title: String
    /// The height the agent asked for, the cap when the page measured taller.
    public var height: Double
    /// `[width, height]` pairs T3 measured the page at, narrowest first.
    public var heights: [[Double]]?
    /// T3's coarse layout of the page at 728 px, drawn as the loading skeleton.
    public var outline: String?

    /// Creates a page reference.
    ///
    /// - Parameters:
    ///   - id: T3's id for the page.
    ///   - url: The page's path on the sidecar, below the token prefix.
    ///   - title: The page's title.
    ///   - height: The height the agent asked for.
    ///   - heights: Measured `[width, height]` pairs, narrowest first.
    ///   - outline: T3's coarse layout of the page, for a loading skeleton.
    public init(id: String, url: String, title: String, height: Double, heights: [[Double]]? = nil, outline: String? = nil) {
        self.id = id
        self.url = url
        self.title = title
        self.height = height
        self.heights = heights
        self.outline = outline
    }
}
