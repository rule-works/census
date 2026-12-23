import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Edge: Hashable, Sendable {
        public let source: Census.Revision.ID
        public let target: Census.Revision.ID
        @Default(false) public let gated: Bool
    }
}
