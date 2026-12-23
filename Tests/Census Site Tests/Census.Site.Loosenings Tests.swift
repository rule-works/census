#if Site && MCP && ISO_9075
    import Census
    import Census_Inventory
    import Census_MCP
    import Census_Pages
    import Census_Store
    import Census_Test_Support
    import Git
    import GitHub_API
    import JSON
    import Model_Context_Protocol_Server
    import SQLite
    import SQLite_SQL
    import Sweep
    import Testing
    import Time

    extension `Census.Site Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Loosenings {
            @Test func `a sweep's loosened test expectation is recorded and the tool lists it with its commit and whether it is named`() async throws {
                let database = try SQLite.Database()
                let store = Census.Store(database)
                try await store.install()
                _ = try await store.place(
                    .init(
                        owners: ["stack"],
                        placements: [.init(repository: .init("stack/alpha")!, visibility: .public, archived: false, statement: .init(class: .atom))],
                        at: .init(secondsSinceUnixEpoch: 1_000),
                        complete: true
                    )
                )
                let commit = "00000000000000000000000000000000000000c1"
                let finding = Sweep::Sweep.Loosening(
                    name: "alpha",
                    owner: "stack",
                    commit: try #require(Git.Object.ID(rawValue: commit)),
                    file: try #require(Git.Path(rawValue: "Tests/Alpha Tests/Alpha Tests.swift")),
                    line: 12,
                    kind: "expectation",
                    test: "adds",
                    named: false
                )
                let work = Census.Sweep.Work(
                    platform: "linux",
                    run: "https://invented.example/runs/9",
                    started: "2026-01-02T03:00:00Z",
                    finished: "2026-01-02T04:00:00Z",
                    rule: "",
                    plan: .object([]),
                    heads: [],
                    results: [],
                    timings: [],
                    toolchains: [],
                    jobs: [],
                    lint: [],
                    expectations: [finding]
                )
                let record = JSON(record: work)
                let sweep = try Census.Sweep(parsing: Array(record.serialize().utf8), organization: "stack")
                #expect(sweep.loosenings.map(\.repository) == ["stack/alpha"])
                _ = try await store.record(sweep)

                let pages = Census.Pages(database)
                let listed = try await pages.loosenings(repository: nil)
                #expect(listed.count == 1)
                #expect(listed.first?.repository == "stack/alpha")
                #expect(listed.first.map { "\($0.commit)" } == commit)
                #expect(listed.first?.named == false)
                let result = try await `Census.Site Tests`.tool("census_loosenings", of: pages)
                #expect(result == listed.json.serialize())
                #expect(result.contains(commit))
            }
        }
    }
#endif
