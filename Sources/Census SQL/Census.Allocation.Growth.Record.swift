#if SQL
    public import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Allocation.Growth {
        @Table("allocationGrowth")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let head: String
            public let target: String
            public let call: String
            public let reason: String
            public let size: Int
            public let calls: Int
            public let bytes: Int
            public let doubledCalls: Int
            public let twiceBytes: Int
            public let budget: Int?
            public let run: String
            public let at: Time.Instant

            public init(_ growth: Census.Allocation.Growth) {
                repository = growth.repository.underlying.lowercased()
                head = growth.head.rawValue
                target = growth.target
                call = growth.call
                reason = ""
                size = Int(clamping: growth.size)
                calls = Int(clamping: growth.small.calls)
                bytes = Int(clamping: growth.small.bytes)
                doubledCalls = Int(clamping: growth.large.calls)
                twiceBytes = Int(clamping: growth.large.bytes)
                budget = growth.budget.map { Int(clamping: $0) }
                run = growth.run
                at = growth.at
            }

            public init(unsized: Census.Allocation.Uncounted, budget: Cardinal? = nil) {
                repository = unsized.repository.underlying.lowercased()
                head = unsized.head.rawValue
                target = unsized.target
                call = unsized.declaration
                reason = unsized.reason
                size = 0
                calls = 0
                bytes = 0
                doubledCalls = 0
                twiceBytes = 0
                self.budget = budget.map { Int(clamping: $0) }
                run = unsized.run
                at = unsized.at
            }
        }
    }

    extension Census.Allocation.Growth {
        public init?(_ record: Record) {
            guard
                record.reason.isEmpty,
                let head = Git.Object.ID(rawValue: record.head),
                let size = UInt(exactly: record.size),
                let calls = UInt(exactly: record.calls),
                let bytes = UInt(exactly: record.bytes),
                let doubledCalls = UInt(exactly: record.doubledCalls),
                let twiceBytes = UInt(exactly: record.twiceBytes)
            else { return nil }
            self.init(
                repository: .init(record.repository),
                head: head,
                target: record.target,
                call: record.call,
                size: Cardinal(size),
                small: .init(calls: Cardinal(calls), bytes: Cardinal(bytes)),
                large: .init(calls: Cardinal(doubledCalls), bytes: Cardinal(twiceBytes)),
                budget: record.budget.flatMap(UInt.init(exactly:)).map { Cardinal($0) },
                run: record.run,
                at: record.at
            )
        }
    }

    extension Census.Allocation.Uncounted {
        public init?(unsized record: Census.Allocation.Growth.Record) {
            guard !record.reason.isEmpty, let head = Git.Object.ID(rawValue: record.head) else { return nil }
            self.init(
                repository: .init(record.repository),
                head: head,
                target: record.target,
                declaration: record.call,
                reason: record.reason,
                run: record.run,
                at: record.at
            )
        }
    }

    extension SQL::SQL.Where where From == Census.Allocation.Growth.Record {
        public func of(_ repository: String) -> Self {
            self.where { $0.repository.eq(repository) }
        }

        public func calls() -> Self { self.where { $0.budget.is(nil) } }

        public func requests() -> Self { self.where { $0.budget.isNot(nil) } }

        public func later(than at: Time.Instant) -> Self { self.where { $0.at.gt(at) } }
    }

    extension Census.Allocation.Growth.Record {
        public static func later(than at: Time.Instant, in repositories: [String]) -> some SQL::SQL.Statement<String> {
            Self.where { $0.repository.in(repositories) }.later(than: at).calls().group { $0.repository }.select { $0.repository }
        }

        public static func removal(of repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            Self.where { $0.repository.in(repositories) }.calls().delete()
        }
    }
#endif
