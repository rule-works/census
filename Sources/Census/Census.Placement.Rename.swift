public import GitHub_API

extension Census.Placement {
    public struct Rename: Hashable, Sendable {
        public let former: GitHub.API.Repository.Slug
        public let repository: GitHub.API.Repository.Slug

        public init(of former: GitHub.API.Repository.Slug, to repository: GitHub.API.Repository.Slug) {
            self.former = former
            self.repository = repository
        }
    }
}

extension Census.Placement {
    public static func renames(of placements: [Census.Placement]) -> [String: Census.Repository.ID] {
        let held = Set(placements.map { $0.repository.description.lowercased() })
        var current: [String: Census.Repository.ID] = [:]
        for placement in placements {
            for former in placement.statement.former where !held.contains(former.lowercased()) {
                current[former.lowercased()] = Census.Repository.ID(placement.repository.description)
            }
        }
        return current
    }
}
