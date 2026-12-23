import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Usage: Hashable, Sendable {
        public let repositories: [Census.Usage.Repository]
        public let traits: Census.Traits
        public let targets: [Census.Target]
        public let declarations: [Census.Declaration]
        public let members: [Census.Member]
        public let extensions: [Census.Extension]
        public let uses: [Census.Member.Use]
        public let calls: [Census.Member.Call]
        public let references: [Census.Reference.Resolved]
        public let written: [Census.Reference]
    }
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
