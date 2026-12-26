#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    public import ISO_9075_3
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func listed<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            let xi: Census.Repository.ID = "stack/xi"
            let head = Git.Object.ID.invented(601)
            let at = Time.Instant(secondsSinceUnixEpoch: 1_000)
            let run = "https://invented.example/listed"
            func growth(_ call: Swift.String, _ small: Cardinal, _ large: Cardinal, budget: Cardinal? = nil) -> Census.Allocation.Growth {
                .init(
                    repository: xi,
                    head: head,
                    target: "Xi",
                    call: call,
                    size: 1024,
                    small: .init(calls: 1, bytes: small),
                    large: .init(calls: 1, bytes: large),
                    budget: budget,
                    run: run,
                    at: at
                )
            }
            func uncounted(_ declaration: Swift.String, _ reason: Swift.String) -> Census.Allocation.Uncounted {
                .init(repository: xi, head: head, target: "Xi", declaration: declaration, reason: reason, run: run, at: at)
            }
            func count(_ call: Swift.String, _ count: Cardinal) -> Census.Allocation.Count {
                .init(repository: xi, head: head, target: "Xi", call: call, count: count, expected: 1, held: count <= 1, run: run, at: at)
            }
            _ = try await store.record(
                Census.Sweep(
                    kind: .linuxRelease,
                    run: run,
                    at: at,
                    results: [],
                    lint: [],
                    gates: [.init(repository: xi, head: head, kind: .allocations, state: .red, detail: "invented", run: run, at: at)],
                    counts: [count("a()", 0), count("b()", 2), count("c()", 1)],
                    uncounted: [uncounted("d()", "generic"), uncounted("e()", "generic"), uncounted("f()", "async")],
                    growth: [growth("g(_:)", 1_000, 1_000), growth("h(_:)", 2_000, 8_000), growth("i(_:)", 2_000, 4_000)],
                    unsized: [uncounted("j(_:)", "no sample value"), uncounted("k(_:)", "no sample value")]
                )
            )
            _ = try await store.record(
                Census.Requests(
                    repository: xi,
                    head: head,
                    run: run,
                    at: at,
                    budget: 5_000,
                    measured: [growth("GET /a", 600, 600, budget: 5_000), growth("GET /b", 4_000, 6_000, budget: 5_000)],
                    unmade: [uncounted("tool xi", "it changes the store")]
                )
            )

            let first = try await store.allocations(repository: xi, limit: 2)
            expect("a limit bounds the calls", first.counts.map(\.call), ["a()", "b()"])
            expect("a limit bounds the calls not counted", first.uncounted.map(\.declaration), ["f()", "d()"])
            expect("what grows more than linearly comes first within the limit", first.growth.map(\.call), ["h(_:)", "i(_:)"])
            expect("what is over its budget comes first within the limit", first.requests.map(\.call), ["GET /b", "GET /a"])
            expect(
                "left counts the rows after the answer, for each list",
                [first.left.counts, first.left.uncounted, first.left.growth, first.left.unsized, first.left.requests, first.left.unmade],
                [1, 1, 1, 0, 0, 0]
            )
            expect(
                "the totals count all rows, whatever the limit",
                [
                    first.totals.counted, first.totals.held, first.totals.uncounted, first.totals.measured, first.totals.superlinear,
                    first.totals.requests, first.totals.superlinearRequests, first.totals.exceeding,
                ],
                [3, 2, 3, 3, 1, 2, 0, 1]
            )
            expect(
                "each repository is summed over all its rows",
                first.repositories.map { "\($0.counted) \($0.held) \($0.uncounted)" },
                ["3 2 3"]
            )
            expect("the reasons are summed, the most frequent first", first.reasons.map { "\($0.reason) \($0.declarations)" }, ["generic 2", "async 1"])
            let one = try await store.allocations(repository: xi, limit: 1)
            expect("a list of reasons leaves the declarations of those not named", one.left.reasons, 1)

            let next = try await store.allocations(repository: xi, limit: 2, after: 2)
            expect("after passes over the rows already read", next.counts.map(\.call), ["c()"])
            expect("the last page leaves none", [next.left.counts, next.left.growth, next.left.uncounted], [0, 0, 0])
            expect("after passes over the calls that grow", next.growth.map(\.call), ["g(_:)"])

            expect(
                "a limit above the most gives the most",
                Census.Query.Allocations(limit: 1_000).limit,
                Census.Allocations.most
            )
            return violations
        }
    }
#endif
