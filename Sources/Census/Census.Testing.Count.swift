public import Cardinal
public import JSON
import JSON_Macros
import Product_Macro

extension Census.Testing {
    @Coded
    @Memberwise
    public struct Count: Hashable, Sendable {
        public let rule: Rule
        public let findings: Cardinal
    }
}

extension Census.Testing.Count: JSON.Coded {}
