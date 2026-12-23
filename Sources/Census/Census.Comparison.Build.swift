public import JSON
import JSON_Macros
import Product_Macro

extension Census.Comparison {
    @Coded
    @Memberwise
    public struct Build: Hashable, Sendable {
        public let platform: Census.Check.Kind
        @Default(nil) public let before: Census.Result?
        @Default(nil) public let after: Census.Result?
    }
}

extension Census.Comparison.Build: JSON.Coded {}
