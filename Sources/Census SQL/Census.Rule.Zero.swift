#if SQL
    public import Census
    public import SQL
    import SQL_Macros

    extension Census.Rule {
        @Table("ruleZeros")
        public struct Zero: SQL::SQL.Table, Hashable, Sendable {
            public let repository: String
            public let rule: String

            public init(repository: String, rule: Census.Rule) {
                self.repository = repository
                self.rule = rule.rawValue
            }
        }
    }

    extension Census.Rule.Zero {
        public static func of(_ repositories: [String]) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.in(repositories) }
        }

        public static func removal(of repository: String) -> SQL::SQL.DeleteOf<Self> {
            let lowered = repository.lowercased()
            return Self.where { $0.repository.eq(lowered) }.delete()
        }
    }
#endif
