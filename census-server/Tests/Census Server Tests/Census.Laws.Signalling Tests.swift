import Census
import Census_Store
import Census_Test_Support
import PostgreSQL
import PostgreSQL_SQL
import PostgreSQL_Test_Support
import Testing

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Census.Laws on PostgreSQL: signalling` {
    @Test func `a sweep's signals follow from its kind's results`() async throws {
        #expect(try await Census.Laws.signalling(on: PostgreSQL.Test.Database.database) == [])
    }
}
