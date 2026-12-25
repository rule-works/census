#if SQL
    public import Census
    public import SQL
    import SQL_Macros
    import Tagged

    extension Census.Signal {
        @Table("signals")
        public struct Record: SQL::SQL.Table, Equatable, Sendable {
            public let repository: String
            public let kind: String
            public let signal: String
            public let detail: String

            public init(_ found: Census.Signal.Found) {
                repository = found.repository.underlying.lowercased()
                kind = found.kind.rawValue
                signal = found.signal.rawValue
                detail = found.detail
            }
        }
    }

    extension Census.Signal.Found {
        public init?(_ record: Census.Signal.Record) {
            guard
                let kind = Census.Check.Kind(rawValue: record.kind),
                let signal = Census.Signal(rawValue: record.signal)
            else { return nil }
            self.init(signal: signal, repository: .init(record.repository), kind: kind, detail: record.detail)
        }
    }

    extension Census.Signal.Record {
        public static func of(repository: String) -> SQL::SQL.Where<Self> {
            Self.where { $0.repository.eq(repository) }
        }

        public static func removal(kind: String) -> SQL::SQL.DeleteOf<Self> {
            let stopped = Census.Signal.stopped.rawValue
            return Self.where { $0.kind.eq(kind) && $0.signal.neq(stopped) }.delete()
        }

        public static func resumption(kind: String, in repositories: [String]) -> SQL::SQL.DeleteOf<Self> {
            let stopped = Census.Signal.stopped.rawValue
            return Self.where { $0.kind.eq(kind) && $0.signal.eq(stopped) && $0.repository.in(repositories) }.delete()
        }
    }

    extension Census.Signal.Record {
        public static func derivation(kind: String) -> SQL::SQL.InsertOf<Self> {
            Self.insert(
                { ($0.repository, $0.kind, $0.signal, $0.detail) },
                select: {
                    SQL::SQL.With {
                        Census.Signal.Judged.statement(kind: kind)
                        Census.Signal.Usual.statement
                        Census.Signal.Unsteady.statement
                    } query: {
                        Self.failing(kind: kind)
                            .union(.all, Self.budget(kind: kind))
                            .union(.all, Self.slowdown(kind: kind))
                            .union(.all, Self.occasional(kind: kind))
                    }
                }
            )
        }

        private static func failing(kind: String) -> some SQL::SQL.Query.Partial<(String, String, String, String)> {
            let failing = [Census.Check.State.red, .notbuilt].map(\.rawValue)
            return Census.Signal.Judged.latest
                .where { $0.state.in(failing) }
                .select { l in
                    let red: some SQL::SQL.Query.Expression<Bool> = l.state.eq(Census.Check.State.red.rawValue)
                    let ended: some SQL::SQL.Query.Expression<Bool> = l.reason.eq(Census.Result.Reason.timeout.rawValue)
                    let signal: some SQL::SQL.Query.Expression<String> = SQL::SQL.Case<Bool, String>()
                        .when(red && ended, then: Census.Signal.timeout.rawValue)
                        .else(Census.Signal.red.rawValue)
                    return (l.repository, kind, signal, l.detail)
                }
        }

        private static func budget(kind: String) -> some SQL::SQL.Query.Partial<(String, String, String, String)> {
            let signal = Census.Signal.budget.rawValue
            return Census.Signal.Judged.latest(.green)
                .where { ($0.testSeconds ?? 0).gt(Census.Signal.limit) }
                .select { l in
                    let seconds: some SQL::SQL.Query.Expression<Int> = l.testSeconds ?? 0
                    let detail = Self.text("its tests took ", seconds.text(), " s, over the budget of \(Census.Signal.limit) s")
                    return (l.repository, kind, signal, detail)
                }
        }

        private static func slowdown(kind: String) -> some SQL::SQL.Query.Partial<(String, String, String, String)> {
            let signal = Census.Signal.slowdown.rawValue
            return Census.Signal.Judged.latest(.green)
                .join(Census.Signal.Usual.median) { l, u in
                    let seconds: some SQL::SQL.Query.Expression<Int> = l.testSeconds ?? 0
                    let twice: some SQL::SQL.Query.Expression<Int> = u.testSeconds * Census.Signal.factor
                    let more: some SQL::SQL.Query.Expression<Int> = u.testSeconds + Census.Signal.floor
                    let slower: some SQL::SQL.Query.Expression<Bool> = seconds.gte(twice) && seconds.gte(more)
                    return u.repository.eq(l.repository) && slower
                }
                .select { l, u in
                    let seconds: some SQL::SQL.Query.Expression<Int> = l.testSeconds ?? 0
                    let took = Self.text("its tests took ", seconds.text(), " s, where they took ")
                    let usual: some SQL::SQL.Query.Expression<String> = u.testSeconds.text() + " s in the seven days before"
                    let detail: some SQL::SQL.Query.Expression<String> = took + usual
                    return (l.repository, kind, signal, detail)
                }
        }

        private static func occasional(kind: String) -> some SQL::SQL.Query.Partial<(String, String, String, String)> {
            let signal = Census.Signal.occasional.rawValue
            return Census.Signal.Unsteady
                .group { $0.repository }
                .select { u in
                    let heads: some SQL::SQL.Query.Expression<String?> = u.head.substr(1, 7).concatenated(separator: ", ", order: u.head)
                    let named: some SQL::SQL.Query.Expression<String> = heads ?? ""
                    let detail = Self.text("head ", named, " was both green and red: a test fails now and then")
                    return (u.repository, kind, signal, detail)
                }
        }

        private static func text(
            _ before: String,
            _ value: some SQL::SQL.Query.Expression<String>,
            _ after: String
        ) -> some SQL::SQL.Query.Expression<String> {
            let opened: some SQL::SQL.Query.Expression<String> = before + value
            return opened + after
        }
    }
#endif
