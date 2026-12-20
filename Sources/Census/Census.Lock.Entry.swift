public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Text
public import Tagged
public import Text

extension Census.Lock {
    // UNFROZEN: A row of a list whose columns are still being designed.
    @Coded
    public struct Entry: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let owner: Census.Declaration.Path
        public let name: String
        public let type: String
        public let isInTests: Bool
        public let reason: String
        public let file: Git.Path
        public let line: Text.Line.Number

        public init(
            repository: Census.Repository.ID,
            owner: Census.Declaration.Path,
            name: String,
            type: String,
            isInTests: Bool = false,
            reason: String = "",
            file: Git.Path,
            line: Text.Line.Number = 1
        ) {
            self.repository = repository
            self.owner = owner
            self.name = name
            self.type = type
            self.isInTests = isInTests
            self.reason = reason
            self.file = file
            self.line = line
        }
    }
}

extension Census.Lock.Entry: JSON.Coded {}
