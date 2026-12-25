#if Store
    import Cardinal
    import Census
    import Census_Store
    import PostgreSQL
    import PostgreSQL_Test_Support
    import Testing

    @Suite(
        .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
        .postgreSQL(configuration: .test, setUp: [])
    )
    struct `Census.Store.storage Tests` {
        @Test func `the storage names the size of the database, its bound and each census table`() async throws {
            let database = try await Live.installed()
            let store = Census.Store(database)
            let storage = try #require(await store.storage())
            let size = try #require(await store.size())
            #expect(size > 0)
            #expect(storage.bytes > 0)
            #expect(storage.bound == Census.Storage.bound)
            #expect(storage.tables.contains { $0.name == "mentions" })
            await database.close()
        }
    }
#endif
