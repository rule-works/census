public import GitHub_API
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Repository: Hashable, Sendable {
        public let id: ID
        public let origin: GitHub.Repository.Slug?
        public let organization: GitHub.Owner.Login
    }
}

extension Census.Repository {
    public typealias ID = Tagged<Census.Repository, String>
}
