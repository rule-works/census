import Census
import Census_Refresh
import Census_Store
import Census_Test_Support
import Git
import GitHub_API
import HTTP_Client
import IETF_RFC_9110
import JSON
import PostgreSQL
import PostgreSQL_SQL
import PostgreSQL_Test_Support
import Sweep
import Tagged
import Testing
import Time

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(1))
)
struct `Moved Sweep Tests` {
    static var record: [UInt8] {
        let results = (0..<150).map { n in
            Sweep::Sweep.Result(name: "r\(n)", owner: "moving", sha: .invented(UInt(n + 1)), state: .green, detail: "", part: "linux-1")
        }
        let header = Sweep::Sweep.Header(
            platform: "linux",
            run: "https://invented.example/runs/moved",
            started: "",
            finished: "2026-01-02T04:05:06Z",
            partial: false,
            scope: "whole",
            tested: [],
            rule: "",
            swift: "",
            image: "",
            jobs: [],
            counts: [:],
            heads: [:],
            parts: []
        )
        return Array(Sweep::Sweep.Record(header: header, results: results).json.serialize().utf8)
    }

    @Test func `a sweep leaves out a repository that moved to an owner the census does not hold`() async throws {
        let database = PostgreSQL.Test.Database.database
        let store = Census.Store(database)
        try await store.install()
        let former = try #require(GitHub.API.Repository.Slug("moving/r140"))
        _ = try await store.state(
            [(former, Census.Repository.Statement())],
            placing: [.init(repository: former, visibility: .public, archived: false)],
            at: .init(secondsSinceUnixEpoch: 1_795_000_000)
        )
        _ = try await store.state(
            [(GitHub.API.Repository.Slug, Census.Repository.Statement)](),
            renaming: [.init(of: former, to: try #require(.init("elsewhere/r140")))],
            at: .init(secondsSinceUnixEpoch: 1_796_000_000)
        )
        let refresh = Census.Refresh(
            database: database,
            source: .init(control: "moving", http: .answered { _ in .init(status: .init(204), headers: [], content: []) }, token: "invented"),
            clock: ContinuousClock(),
            now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
            say: { _ in }
        )
        let recorded = try await refresh.swept(Self.record)
        #expect(recorded.left == ["moving/r140"])
        #expect(recorded.results == 149)
        #expect(try await store.results(repository: "elsewhere/r140").isEmpty)
        #expect(try await store.results(repository: "moving/r149").count == 1)
    }
}
