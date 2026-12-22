public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged

extension Census.Testing {
    @Coded
    public struct Place: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let name: String
        public let file: Git.Path
        public let line: Cardinal

        public init(repository: Census.Repository.ID, name: String, file: Git.Path, line: Cardinal) {
            self.repository = repository
            self.name = name
            self.file = file
            self.line = line
        }
    }
}

extension Census.Testing.Place: JSON.Coded {}
