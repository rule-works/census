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
    struct `Census.Store.reclaim Tests` {
        @Test func `making room gives the space of removed rows back to the disk and keeps the rows`() async throws {
            let database = try await Live.installed()
            _ = try await database.execute(
                """
                INSERT INTO census."mentions" ("revision", "package", "target", "file", "name", "lines")
                SELECT n, 'package', 'target', 'file', repeat('name', 40), '1' FROM generate_series(1, 60000) AS n
                """
            )
            _ = try await database.execute(#"DELETE FROM census."mentions" WHERE "revision" > 100"#)
            let size: ISO.`9075`.`2`.Fragment = "SELECT pg_total_relation_size('census.mentions')::text"
            let before = try #require(try await Live.texts(size, on: database).first.flatMap { Int($0) })
            var after = before
            for _ in 1...50 where after >= 200_000 {
                try await Census.Store(database).reclaim(keeping: 30)
                after = try #require(try await Live.texts(size, on: database).first.flatMap { Int($0) })
                if after >= 200_000 { try await Task.sleep(for: .milliseconds(500)) }
            }
            #expect(before > 8_388_608)
            #expect(after < 200_000)
            #expect(try await Live.texts(#"SELECT count(*)::text FROM census."mentions""#, on: database) == ["100"])
            await database.close()
        }
    }
#endif
