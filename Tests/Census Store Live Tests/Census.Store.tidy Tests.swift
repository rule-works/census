#if Store
    import Census
    import Census_Store
    import PostgreSQL
    import PostgreSQL_SQL
    import PostgreSQL_Test_Support
    import SQL
    import Testing

    @Suite(
        .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
        .postgreSQL(configuration: .test, setUp: [])
    )
    struct `Census.Store.tidy Tests` {
        @Test func `every census table is vacuumed after 2,000 dead rows, whatever its size, and a second call changes nothing`() async throws {
            let database = try await Live.installed()
            let late: ISO.`9075`.`2`.Fragment = """
                SELECT relname::text FROM pg_class WHERE relnamespace = 'census'::regnamespace AND relkind = 'r'
                AND NOT coalesce(reloptions, '{}') @> ARRAY['autovacuum_vacuum_scale_factor=0', 'autovacuum_vacuum_threshold=2000']
                """
            #expect(try await Live.texts(late, on: database).contains("mentions"))
            try await Census.Store(database).tidy()
            #expect(try await Live.texts(late, on: database) == [])
            try await Census.Store(database).tidy()
            #expect(try await Live.texts(late, on: database) == [])
            await database.close()
        }
    }
#endif
