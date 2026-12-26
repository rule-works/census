public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census {
    @Coded(nulls: .omitted)
    @Memberwise
    public struct Findings: Hashable, Sendable {
        public let findings: [Census.Finding]
        public let rules: [Census.Rule.Reading]
        public var sameShapes: [Census.Finding]? = nil
        public var apart: [Census.Finding]? = nil
    }
}

extension Census.Findings: JSON.Coded {}
