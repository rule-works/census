public import GitHub_API
import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Repository: Hashable, Sendable {
        public let id: ID
        public let origin: GitHub.API.Repository.Slug?
        public let organization: GitHub.API.Owner.Login
    }
}

extension Census.Repository {
    public typealias ID = Tagged<Census.Repository, String>
}
