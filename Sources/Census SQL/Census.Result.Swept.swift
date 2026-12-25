#if SQL
    import Cardinal
    public import Census
    import Git
    public import SQL
    import SQL_Macros
    import Tagged
    public import Time

    extension Census.Result {
        @Selection
        public struct Swept: Equatable, Sendable {
            public let sweep: Int
            public let kind: String
            public let repository: String
            public let head: String
            public let state: String
            public let reason: String
            public let detail: String
            public let tests: Int?
            public let passed: Int?
            public let untested: String?
            public let unpassed: String?
            public let testSeconds: Int?
            public let seconds: Int?
            public let run: String
            public let at: Time.Instant
        }
    }

    extension Census.Result {
        public init?(_ swept: Swept) {
            guard let kind = Census.Check.Kind(rawValue: swept.kind) else { return nil }
            self.init(swept, kind: kind)
        }

        public init?(_ swept: Swept, kind: Census.Check.Kind) {
            func cardinal(_ value: Int?) -> Cardinal? { value.flatMap { UInt(exactly: $0) }.map(Cardinal.init) }
            guard
                let head = Git.Object.ID(rawValue: swept.head),
                let state = Census.Check.State(rawValue: swept.state)
            else { return nil }
            self.init(
                repository: .init(swept.repository),
                head: head,
                kind: kind,
                state: state,
                reason: Reason(rawValue: swept.reason),
                detail: swept.detail,
                tests: cardinal(swept.tests),
                passed: cardinal(swept.passed),
                untested: swept.untested,
                unpassed: swept.unpassed.flatMap(Census.Stored.unpassed),
                testSeconds: cardinal(swept.testSeconds),
                seconds: cardinal(swept.seconds),
                run: swept.run,
                at: swept.at
            )
        }
    }

    extension Census.Result.Swept {
        public static func of(kind: String) -> some SQL::SQL.Statement<Self> {
            Census.Result.Record
                .join(Census.Sweep.Record.all) { r, s in r.sweep.eq(s.id) && s.kind.eq(kind) }
                .order { r, s in (s.id, r.repository) }
                .select { r, s in Self.columns(r, s) }
        }

        public static func of(repository: String, kind: String?, newest limit: Cardinal?, outside baselines: [String] = []) -> some SQL::SQL.Statement<Self> {
            var found = Census.Result.Record
                .join(Census.Sweep.Record.all) { r, s in r.sweep.eq(s.id) && r.repository.eq(repository) }
            if let kind { found = found.where { _, s in s.kind.eq(kind) } }
            if !baselines.isEmpty { found = found.where { r, _ in !r.head.in(baselines) } }
            if let limit { found = found.where { _, s in Self.newer(than: s, in: repository, outside: baselines).lt(Int(clamping: limit)) } }
            return
                found
                .order { _, s in (s.at.desc(), s.kind) }
                .select { r, s in Self.columns(r, s) }
        }

        private static func newer(than s: Census.Sweep.Record.Definition, in repository: String, outside baselines: [String]) -> some SQL::SQL.Query.Expression<Int> {
            var later = Census.Result.Record.join(Census.Sweep.Record.all) { r2, s2 in
                let held: some SQL::SQL.Query.Expression<Bool> = r2.sweep.eq(s2.id) && r2.repository.eq(repository)
                let after: some SQL::SQL.Query.Expression<Bool> = s2.kind.eq(s.kind) && s2.at.gt(s.at)
                return held && after
            }
            if !baselines.isEmpty { later = later.where { r2, _ in !r2.head.in(baselines) } }
            return later.select { r2, _ in r2.sweep.count() }
        }

        static func columns(_ r: Census.Result.Record.Definition, _ s: Census.Sweep.Record.Definition) -> Columns {
            Columns(
                sweep: r.sweep,
                kind: s.kind,
                repository: r.repository,
                head: r.head,
                state: r.state,
                reason: r.reason,
                detail: r.detail,
                tests: r.tests,
                passed: r.passed,
                untested: r.untested,
                unpassed: r.unpassed,
                testSeconds: r.testSeconds,
                seconds: r.seconds,
                run: s.run,
                at: s.at
            )
        }
    }
#endif
