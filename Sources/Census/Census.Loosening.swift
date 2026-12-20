public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
public import Time

extension Census {
    @Coded
    public struct Loosening: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let commit: Git.Object.ID
        public let file: Git.Path
        public let line: Cardinal
        public let kind: String
        public let test: String
        public let named: Bool
        public let run: String
        public let at: Time.Instant

        public init(
            repository: Census.Repository.ID,
            commit: Git.Object.ID,
            file: Git.Path,
            line: Cardinal,
            kind: String,
            test: String,
            named: Bool,
            run: String,
            at: Time.Instant
        ) {
            self.repository = repository
            self.commit = commit
            self.file = file
            self.line = line
            self.kind = kind
            self.test = test
            self.named = named
            self.run = run
            self.at = at
        }
    }
}

extension Census.Loosening {
    public static var listed: Cardinal { 100 }
}

extension Census.Loosening: JSON.Coded {}
