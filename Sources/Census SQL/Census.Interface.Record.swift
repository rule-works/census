#if SQL
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Interface {
        @Table("interfaces")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let platform: String
            public let run: String
            public let at: Time.Instant

            public init(_ interface: Census.Interface) {
                repository = interface.repository.underlying.lowercased()
                head = interface.head.rawValue
                platform = interface.platform
                run = interface.run
                at = interface.at
            }
        }
    }

    extension Census.Interface.Record {
        public static func of(_ repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func later(than held: Self) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(held.repository) && $0.at.gt(held.at) }
        }

        public static func removal(of repository: String) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.eq(repository) }.delete()
        }
    }

    extension Census.Interface.Record {
        public static func held(under repositories: [Swift.String]) -> SQL::SQL.Select<Swift.String, Self, ()> {
            Self.where { $0.repository.in(repositories) }.select { $0.repository }
        }

        public static func newest(of repositories: [Swift.String]) -> SQL::SQL.SelectOf<Self> {
            Self.where { $0.repository.in(repositories) }.order { ($0.at.desc(), $0.repository) }.limit(1)
        }

        public static func removal(ofAll repositories: [Swift.String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.delete()
        }

        public static func renaming(_ repositories: [Swift.String], to current: Swift.String) -> SQL::SQL.UpdateOf<Self> {
            Self.where { $0.repository.in(repositories) }.update { $0.repository = current }
        }
    }
#endif
