#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    public import Time

    extension Census.Launch {
        @Table("launches")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let at: Time.Instant

            public init(repository: String, at: Time.Instant) {
                self.repository = repository
                self.at = at
            }
        }
    }

    extension Census.Launch.Record {
        public static func first(of repositories: [String]) -> some SQL::SQL.Statement<Time.Instant> {
            Self.where { $0.repository.in(repositories) }.order { $0.at }.limit(1).select { $0.at }
        }

        public static func keeping(_ record: Self) -> SQL::SQL.InsertOf<Self> {
            Self.insert(values: { record }, existing: { $0.repository })
        }
    }
#endif
