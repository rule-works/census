import Product_Macro
public import Tagged

extension Census {
    public enum Usage {}
}

extension Census.Usage {
    @Memberwise
    public struct Repository: Hashable, Sendable {
        public let id: Census.Repository.ID
        public let `class`: Census.Repository.Class?
        public let isRead: Bool
        public let isNamed: Bool
    }
}
