public import Git
import Git_JSON
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Repository.Statement {
    @Coded
    @Memberwise
    public struct Baseline: Hashable, Sendable {
        @Default(nil) public let version: String?
        public let commit: Git.Object.ID
    }
}

extension Census.Repository.Statement.Baseline: JSON.Coded {}
