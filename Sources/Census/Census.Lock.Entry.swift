public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Text
import Product_Macro
public import Tagged
public import Text

extension Census.Lock {
    // UNFROZEN: A row of a list whose columns are still being designed.
    @Coded
    @Memberwise
    public struct Entry: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let owner: Census.Declaration.Path
        public let name: String
        public let type: String
        @Default(false) public let isInTests: Bool
        @Default("") public let reason: String
        public let file: Git.Path
        @Default(1) public let line: Text.Line.Number
    }
}

extension Census.Lock.Entry: JSON.Coded {}
