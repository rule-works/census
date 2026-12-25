#if Store && Rules
    import Census
    import Census_Store
    import Census_Test_Support
    import GitHub_API
    import SQLite
    import SQLite_SQL
    import Synchronization
    import Tagged
    import Testing
    import Time

    @Suite struct `Census.Store.derive Tests` {
        static func said(by store: Census.Store<SQLite.Database>) async -> [String] {
            let lines = Mutex<[String]>([])
            await store.derive(saying: { line in lines.withLock { $0.append(line) } })
            return lines.withLock { $0 }
        }

        @Test func `deriving says which run it derived, and says nothing when there is nothing left`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            _ = try await store.ingest(Census.Laws.Fleet(4).reading(at: 0))
            _ = try await store.place(
                .init(
                    owners: ["stack"],
                    placements: [
                        .init(
                            repository: try #require(.init("stack/\(Census.Laws.Fleet.name(1))")),
                            visibility: .public,
                            archived: false,
                            statement: .init(class: .product)
                        )
                    ],
                    at: Time.Instant(secondsSinceUnixEpoch: 1000),
                    complete: true
                )
            )
            let first = await Self.said(by: store)
            #expect(first.count == 1)
            #expect(first.allSatisfy { $0.hasPrefix("census: run ") && $0.hasSuffix(" was derived") })
            #expect(await Self.said(by: store) == [])
        }

        @Test func `deriving says why the latest run was not derived`() async throws {
            let said = await Self.said(by: Census.Store(try SQLite.Database()))
            #expect(said.count == 1)
            #expect(said.allSatisfy { $0.hasPrefix("census: the latest run was not derived: ") })
        }
    }
#endif
