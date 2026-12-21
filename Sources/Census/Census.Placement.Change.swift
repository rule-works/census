public import GitHub

extension Census.Placement {
    public struct Change: Hashable, Sendable {
        public let repository: GitHub.Repository.Slug
        public let visibility: GitHub.Repository.Visibility?
        public let archived: Bool?

        public init(repository: GitHub.Repository.Slug, visibility: GitHub.Repository.Visibility?, archived: Bool?) {
            self.repository = repository
            self.visibility = visibility
            self.archived = archived
        }
    }
}

extension Census.Placement.Change {
    public init(_ placement: Census.Placement) {
        self.init(repository: placement.repository, visibility: placement.visibility, archived: placement.archived)
    }
}
