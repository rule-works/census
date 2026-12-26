public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Allocations {
    @Coded
    @Memberwise
    public struct Summary: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: Git.Object.ID?
        public let counted: Cardinal
        public let held: Cardinal
        public let uncounted: Cardinal
    }
}

extension Census.Allocations.Summary: JSON.Coded {}
