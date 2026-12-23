#if SQL
    import Cardinal
    public import Census
    public import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Growth.Target {
        // UNFROZEN: A row of a table whose columns are still being designed.
        @Table("targetLines")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let target: String
            public let lines: Int
            public let at: Time.Instant

            public init(_ target: Census.Growth.Target, of growth: Census.Growth) {
                repository = growth.repository.underlying.lowercased()
                head = growth.head.rawValue
                self.target = target.name
                lines = Int(clamping: target.lines)
                at = growth.at
            }
        }
    }

    extension Census.Growth.Target {
        public init(_ record: Record) {
            self.init(name: record.target, lines: Cardinal(UInt(max(0, record.lines))))
        }
    }

    extension SQL.Where where From == Census.Growth.Target.Record {
        public func of(_ repository: Census.Repository.ID) -> Self {
            self.where { $0.repository.eq(repository.underlying.lowercased()) }
        }

        public func at(_ head: Git.Object.ID) -> Self { self.where { $0.head.eq(head.description) } }

        public func before(_ moment: Time.Instant) -> Self { self.where { $0.at.lt(moment) } }

        public func held(before growth: Census.Growth) -> Self {
            let own = of(growth.repository)
            let earlier = own.before(growth.at).where { $0.head.neq(growth.head.description) }
            return own.where { $0.head.in(earlier.order { ($0.at.desc(), $0.head, $0.target) }.limit(1).select { $0.head }) }
        }
    }
#endif
