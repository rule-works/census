#if SQL
    public import Census
    public import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Testing.Count {
        // UNFROZEN: A row of a table whose columns are still being designed.
        @Table("testCounts")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let rule: String
            public let findings: Int
            public let platform: String
            public let run: String
            public let at: Time.Instant

            public init(_ count: Census.Testing.Count, of testing: Census.Testing) {
                repository = testing.repository.underlying.lowercased()
                head = testing.head.rawValue
                rule = count.rule.rawValue
                findings = Int(clamping: count.findings)
                platform = testing.platform
                run = testing.run
                at = testing.at
            }
        }
    }

    extension Census.Testing.Count.Record {
        public static func of(_ repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func held(_ repositories: [String]) -> some SQL::SQL.Statement<String> {
            Self.where { $0.repository.in(repositories) }.distinct().select { $0.repository }
        }
    }

    extension SQL.Where where From == Census.Testing.Count.Record {
        public func at(_ head: Git.Object.ID) -> Self { self.where { $0.head.eq(head.rawValue) } }

        public func after(_ moment: Time.Instant) -> Self { self.where { $0.at.gt(moment) } }

        public func before(_ moment: Time.Instant) -> Self { self.where { $0.at.lt(moment) } }

        public func newest() -> SQL::SQL.SelectOf<From> { order { ($0.at.desc(), $0.head, $0.rule) } }
    }
#endif
