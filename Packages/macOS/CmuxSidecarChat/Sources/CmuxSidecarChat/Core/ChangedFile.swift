/// A file an agent's turn changed, with its line counts.
public struct ChangedFile: Codable, Hashable, Sendable {
    /// The file's path, relative to the session's working directory.
    public var path: String
    /// Lines added.
    public var adds: Int
    /// Lines removed.
    public var dels: Int
    /// Git's status for the file, such as `modified`, `added` or `deleted`.
    public var status: String

    /// Creates a changed file.
    ///
    /// - Parameters:
    ///   - path: The file's path, relative to the working directory.
    ///   - adds: Lines added.
    ///   - dels: Lines removed.
    ///   - status: Git's status for the file.
    public init(path: String, adds: Int, dels: Int, status: String) {
        self.path = path
        self.adds = adds
        self.dels = dels
        self.status = status
    }
}
