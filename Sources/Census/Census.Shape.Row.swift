import Product_Macro

extension Census.Shape {
    @Memberwise
    public struct Row: Hashable, Sendable {
        public let kind: Census.Declaration.Kind
        public let text: String
        public let bearer: Bearer
    }
}
