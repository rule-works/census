#if Store && Rules
    import Cardinal
    public import Census
    import Census_Store
    import Git
    public import ISO_9075_Call_Level_Interface
    import Tagged
    import Time

    extension Census.Laws {
        public static func requested<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            let nu: Census.Repository.ID = "stack/nu"
            let head = Git.Object.ID.invented(303)
            func growth(_ call: String, _ small: Cardinal, _ large: Cardinal, budget: Cardinal?, at: Time.Instant) -> Census.Allocation.Growth {
                .init(
                    repository: nu,
                    head: head,
                    target: "Nu Server",
                    call: call,
                    size: 1024,
                    small: .init(calls: 1, bytes: small),
                    large: .init(calls: 1, bytes: large),
                    budget: budget,
                    run: "https://invented.example/requests",
                    at: at
                )
            }
            func requests(at seconds: Int64, _ measured: [(String, Cardinal, Cardinal)]) -> Census.Requests {
                let at = Time.Instant(secondsSinceUnixEpoch: seconds)
                return .init(
                    repository: nu,
                    head: head,
                    run: "https://invented.example/requests",
                    at: at,
                    budget: 50_000,
                    measured: measured.map { growth($0, $1, $2, budget: 50_000, at: at) },
                    unmade: [
                        .init(
                            repository: nu,
                            head: head,
                            target: "Nu Server",
                            declaration: "tool nu_write",
                            reason: "it changes the store",
                            run: "https://invented.example/requests",
                            at: at
                        )
                    ]
                )
            }
            func sweep(at seconds: Int64) -> Census.Sweep {
                let at = Time.Instant(secondsSinceUnixEpoch: seconds)
                return .init(
                    kind: .linux,
                    run: "https://invented.example/sweep",
                    at: at,
                    results: [],
                    lint: [],
                    gates: [],
                    growth: [growth("Nu.sum(_:)", 1_000, 2_000, budget: nil, at: at)]
                )
            }

            _ = try await store.record(sweep(at: 1_000))
            let written = try await store.record(
                requests(at: 2_000, [("GET /a", 600, 600), ("GET /b", 10_000, 40_000), ("GET /c", 30_000, 60_000), ("GET /d", 25_000, 50_000)])
            )
            expect("each request is written, measured or not", written, 5)
            let held = try await store.allocations(repository: nu)
            expect(
                "the requests over their budget come first, then those that grow more than linearly",
                held.requests.map { "\($0.call) \($0.grows) \($0.exceeds ? "over" : "held")" },
                ["GET /c linear over", "GET /b more than linear held", "GET /d linear held", "GET /a constant held"]
            )
            expect("a request that was not made is held with its reason", held.unmade.map(\.reason), ["it changes the store"])
            expect("a library's calls stand apart from the requests", held.growth.map(\.call), ["Nu.sum(_:)"])
            expect("a library's call has no budget and is over none", held.growth.map(\.exceeds), [false])
            expect("the whole fleet's answer holds the requests", try await store.allocations().requests.count, 4)

            let first = Time.Instant(secondsSinceUnixEpoch: 1_500)
            _ = try await store.record(sweep(at: 1_500))
            expect("a sweep earlier than the requests is recorded", try await store.allocations(repository: nu).growth.map(\.at), [first])
            _ = try await store.record(sweep(at: 3_000))
            expect("a sweep's calls leave the requests held", try await store.allocations(repository: nu).requests.count, 4)

            expect("an earlier measurement writes nothing", try await store.record(requests(at: 1_900, [("GET /old", 1, 1)])), 0)
            _ = try await store.record(requests(at: 2_500, [("GET /a", 600, 600)]))
            let later = try await store.allocations(repository: nu)
            expect("a later measurement replaces the requests, and no call of a library", [later.requests.map(\.call), later.growth.map(\.call)], [["GET /a"], ["Nu.sum(_:)"]])
            return violations
        }
    }
#endif
