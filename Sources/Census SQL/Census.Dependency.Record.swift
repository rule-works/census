#if SQL
    public import Census
    import GitHub_API
    import Package_Manager_Model
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Dependency {
        @Table("packageDependencies")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let identity: String
            public let kind: String
            public let location: String
            public let requirement: String
            public let traits: String
            public let repository: String?
            public let conditions: String

            public init(_ dependency: Census.Dependency, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                package = dependency.package.underlying
                identity = dependency.identity.underlying
                kind = dependency.kind.rawValue
                location = dependency.location
                requirement = dependency.requirement
                traits = Census.Stored.list(dependency.traits)
                repository = GitHub.API.Repository.Slug(dependency)?.description.lowercased()
                conditions = Census.Stored.list(dependency.conditions)
            }
        }
    }

    extension Census.Dependency.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }

    extension Census.Dependency.Record {
        public var fact: Census.Dependency? {
            guard let kind = Census.Dependency.Kind(rawValue: kind) else { return nil }
            return .init(
                package: .init(package),
                identity: .init(identity),
                kind: kind,
                location: location,
                requirement: requirement,
                traits: Census.Stored.strings(traits),
                conditions: Census.Stored.strings(conditions)
            )
        }

        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }
    }
#endif
