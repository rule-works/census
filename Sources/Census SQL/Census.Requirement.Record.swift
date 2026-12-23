#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Tagged

    extension Census.Requirement {
        @Table("targetDependencies")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let revision: Int
            public let package: String
            public let target: String
            public let kind: String
            public let name: String
            public let provider: String?
            public let platforms: String
            public let traits: String

            public init(_ dependency: Census.Requirement, revision: Census.Revision.ID) {
                self.revision = revision.underlying
                package = dependency.package.underlying
                target = dependency.target.underlying
                kind = dependency.kind.rawValue
                name = dependency.name
                provider = dependency.provider?.underlying
                platforms = Census.Stored.list(dependency.platforms)
                traits = Census.Stored.list(dependency.traits)
            }
        }
    }

    extension Census.Requirement.Record {
        public static func removal(of revisions: [Int]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.revision.in(revisions) }.delete()
        }
    }

    extension Census.Requirement.Record {
        public var fact: Census.Requirement? {
            guard let kind = Census.Requirement.Kind(rawValue: kind) else { return nil }
            return .init(
                package: .init(package),
                target: .init(target),
                kind: kind,
                name: name,
                provider: provider.map { .init($0) },
                platforms: Census.Stored.strings(platforms),
                traits: Census.Stored.strings(traits)
            )
        }

        public static func of(_ revision: Int) -> SQL::SQL.Where<Self> {
            Self.where { $0.revision.eq(revision) }
        }
    }
#endif
