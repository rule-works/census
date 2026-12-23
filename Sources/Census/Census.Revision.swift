public import Git
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Revision: Hashable, Sendable {
        public let repository: Census.Repository
        public let commit: Git.Object.ID
        @Default(false) public let dirty: Bool
    }
}

extension Census.Revision {
    public typealias ID = Tagged<Census.Revision, Int>
}
