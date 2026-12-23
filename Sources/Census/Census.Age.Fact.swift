public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import JSON_Time
import Product_Macro
public import Time

extension Census.Age {
    @Coded
    @Memberwise
    public struct Fact: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let source: Source
        @Default(nil) public let tool: Census.Lint.Tool?
        @Default(nil) public let kind: Census.Check.Kind?
        public let head: Git.Object.ID
        public let at: Time.Instant
    }
}

extension Census.Age.Fact: JSON.Coded {}
