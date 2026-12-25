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
        public let isFork: Bool
        public let isPublic: Bool
    }
}

extension Census.Usage.Repository {
    public var isNamed: Bool { !isFork && isPublic }

    public var isClosed: Bool { !isPublic || `class` == .product || `class` == .host }
}
