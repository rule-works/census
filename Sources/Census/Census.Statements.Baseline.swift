public import Git
import Git_JSON
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Statements {
    @Coded
    @Memberwise
    public struct Baseline: Hashable, Sendable {
        public let version: String
        public let commit: Git.Object.ID
    }
}

extension Census.Statements.Baseline: JSON.Coded {}
