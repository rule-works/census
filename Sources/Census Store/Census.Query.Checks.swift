#if Store
    import Tagged
    public import Census
    public import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_Call_Level_Interface
    public import SQL

    extension Census.Query {
        public struct Checks: Sendable {
            public let asked: Census.Pages.Checks.Input

            public init(_ asked: Census.Pages.Checks.Input) {
                self.asked = asked
            }
        }
    }

    extension Census.Query.Checks: SQL::SQL.Transaction {
        public func run(_ connection: borrowing some ISO.`9075`.Connection & ~Copyable & ~Escapable) throws(ISO.`9075`.Error) -> [Census.Check] {
            let (kind, state) = (asked.kind, asked.state)
            let rows = try Census.Check.Record.latest(asked).fetch.all(connection)
            var latest: [Swift.String: Census.Check] = [:]
            for check in rows.compactMap({ row in try? row.value() }) {
                latest["\(check.repository.underlying)\u{0}\(check.kind.rawValue)"] = check
            }
            if kind == nil || kind == .lint {
                var standing: [Swift.String: [Census.Lint]] = [:]
                for count in try Census.Lint.Record.standing(repository: asked.repository).fetch.all(connection).compactMap(Census.Lint.init) {
                    standing[count.repository.underlying, default: []].append(count)
                }
                for (name, counts) in standing {
                    guard let check = Census.Check(lint: counts), state == nil || state == check.state else { continue }
                    latest["\(name)\u{0}\(check.kind.rawValue)"] = check
                }
            }
            let kinds = Census.Check.Kind.allCases
            return latest.values.sorted { first, second in
                if first.repository != second.repository {
                    return first.repository.underlying.utf8.lexicographicallyPrecedes(second.repository.underlying.utf8)
                }
                return (kinds.firstIndex(of: first.kind) ?? 0) < (kinds.firstIndex(of: second.kind) ?? 0)
            }
        }
    }
#endif
