public import Cardinal
public import Git

extension Census.Testing {
    // UNFROZEN: A record of fields still being designed.
    public struct Body: Hashable, Sendable {
        public let name: String
        public let file: Git.Path
        public let line: Cardinal
        public let digest: String

        public init(name: String, file: Git.Path, line: Cardinal, digest: String) {
            self.name = name
            self.file = file
            self.line = line
            self.digest = digest
        }
    }
}
