public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Findings: Hashable, Sendable {
        public let findings: [Census.Finding]
        public let rules: [Census.Rule.Reading]
    }
}

extension Census.Findings: JSON.Coded {}
