#if Store && Rules
    import Census
    import Census_Rules
    import Census_Store
    import Census_Test_Support
    import GitHub_API
    import SQLite
    import SQLite_SQL
    import Tagged
    import Testing
    import Time

    @Suite struct `Census.Finding.Cache Tests` {
        static func placed(_ count: Int) throws -> Census.Placement.Listing {
            let placements = try (0..<count).map { number in
                Census.Placement(
                    repository: try #require(.init("stack/\(Census.Laws.Fleet.name(number))")),
                    visibility: number == 3 ? .private : .public,
                    archived: false,
                    statement: .init(class: nil)
                )
            }
            return .init(owners: ["stack"], placements: placements, at: Time.Instant(secondsSinceUnixEpoch: 1000), complete: true)
        }

        @Test func `each read answers the usage rules of the newest run, for the public repositories, as a first read does`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            _ = try await store.place(Self.placed(40))
            let cache = Census.Finding.Cache(database)
            var fleet = Census.Laws.Fleet(40)
            for (step, editions) in [[:], [7: 1], [7: 1, 0: 1]].enumerated() {
                fleet.editions = editions
                _ = try await store.ingest(fleet.reading(at: step))
                let answered = try #require(await cache.read(Census.Rule.usage))
                let first = try await Census.Rules(database).findings(of: Census.Rule.usage)
                #expect(!answered.isEmpty)
                #expect(Set(answered) == Set(first.filter { $0.repository.underlying != "stack/part3" }))
                #expect(await cache.read([.unreached]) == answered.filter { $0.rule == .unreached })
            }
        }
    }
#endif
