public import JSON
import JSON_Macros
import Product_Macro

extension Census.Lint {
    @Coded
    @Memberwise
    public struct Rules: Hashable, Sendable {
        public let totals: [Census.Lint.Total]
        public let counts: [Census.Lint.Count]
    }
}

extension Census.Lint.Rules: JSON.Coded {}
