public import GitHub_API
import Product_Macro

extension Census.Placement {
    @Memberwise
    public struct Change: Hashable, Sendable {
        public let repository: GitHub.API.Repository.Slug
        public let visibility: GitHub.API.Repository.Visibility?
        public let archived: Bool?
    }
}

extension Census.Placement.Change {
    public init(_ placement: Census.Placement) {
        self.init(repository: placement.repository, visibility: placement.visibility, archived: placement.archived)
    }
}
