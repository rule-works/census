#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    public import ISO_9075_Call_Level_Interface
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func signalling<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            let store = Census.Store(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            let cases = Signalled.all
            let days = Swift.Set(cases.flatMap { $0.results.map(\.day) }).sorted()
            for day in days {
                let at = Time.Instant(secondsSinceUnixEpoch: 20_000 * 86_400 + day * 86_400)
                let run = "https://invented.example/signalling/\(day)"
                let results = cases.enumerated().flatMap { index, each in
                    each.results.filter { $0.day == day }.map { result in
                        Census.Result(
                            repository: .init("signalling/r\(index)"),
                            head: .invented(result.head),
                            kind: .linux,
                            state: result.state,
                            reason: result.reason,
                            detail: result.detail,
                            testSeconds: result.seconds,
                            run: run,
                            at: at
                        )
                    }
                }
                _ = try await store.record(Census.Sweep(kind: .linux, run: run, at: at, jobs: [], results: results, lint: []))
            }
            try await database.write { connection throws(ISO.`9075`.Error) in
                try Census.Query.Signalling(.linux).run(connection)
            }
            for (index, each) in cases.enumerated() {
                let actual = try await store.signals(repository: .init("signalling/r\(index)")).map { "\($0.signal): \($0.detail)" }
                if actual != each.signals {
                    violations.append(.init(law: each.law, expected: "\(each.signals)", actual: "\(actual)"))
                }
            }
            return violations
        }
    }
#endif
