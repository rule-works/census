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
    }
#endif
