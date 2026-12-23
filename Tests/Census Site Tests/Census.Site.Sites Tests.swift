#if Site && MCP && ISO_9075
    import Cardinal
    import Census
    import Census_Inventory
    import Census_MCP
    import Census_Pages
    import Census_Site
    import Census_Store
    import Census_Test_Support
    import Git
    import GitHub_API
    import IETF_RFC_9110
    import JSON
    import Model_Context_Protocol_Server
    import SQLite
    import SQLite_SQL
    import Sweep
    import Testing
    import Time

    extension `Census.Site Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Sites {
            @Test func `a posted record's sites are stored, and the tool and the page give each file, line and message`() async throws {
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
                func site(_ file: String, _ line: Cardinal, _ column: Cardinal, _ message: String) throws -> Sweep::Sweep.Lint.Site {
                    .init(
                        tool: "swift-linter",
                        rule: "claimed path owner",
                        severity: "error",
                        file: try #require(Git.Path(rawValue: file)),
                        line: line,
                        column: column,
                        message: message
                    )
                }
                let lint = Sweep::Sweep.Lint.Reading(
                    name: "alpha",
                    owner: "stack",
                    sha: .invented(161),
                    measured: true,
                    source: 1,
                    findings: ["swift-linter": 2, "swift-format": 0, "swiftlint": 0],
                    notes: [:],
                    rules: [.init(tool: "swift-linter", rule: "claimed path owner", severity: "error", findings: 2)],
                    tools: [],
                    unmeasured: 0,
                    reason: "",
                    package: 0,
                    first: "",
                    seconds: 1,
                    sites: [
                        try site("Sources/Alpha/Alpha.swift", 7, 3, "the path is claimed"),
                        try site("Sources/Alpha/Beta.swift", 1, 1, "the path is claimed too"),
                    ]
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
                    lint: [.read(lint)]
                )
                let sweep = try Census.Sweep(parsing: Array(JSON(record: work).serialize().utf8), organization: "stack")
                _ = try await store.record(sweep)

                let pages = Census.Pages(database)
                let direct = try await pages.sites(repository: "stack/alpha", tool: nil, rule: "claimed path owner", limit: 1, after: nil)
                #expect(direct.sites.map { "\($0.file):\($0.line):\($0.column)" } == ["Sources/Alpha/Alpha.swift:7:3"])
                #expect(direct.left == 1)
                #expect(direct.head == Git.Object.ID.invented(161))
                #expect(direct.kept.map { "\($0.findings) \($0.kept)" } == ["2 2"])

                let asked: [(String, JSON)] = [("repository", .string("stack/alpha")), ("rule", .string("claimed path owner")), ("limit", .number(1))]
                #expect(try await `Census.Site Tests`.tool("census_sites", asked, of: pages) == direct.json.serialize())
                let next = try await `Census.Site Tests`.tool("census_sites", [("repository", .string("stack/alpha")), ("after", .number(1))], of: pages)
                #expect(next.contains("Sources/Alpha/Beta.swift") && !next.contains("Sources/Alpha/Alpha.swift"))

                let site = Census.Site(pages: pages)
                let page = await `Census.Site Tests`.get("/repositories/sites.json?repository=stack%2Falpha&rule=claimed%20path%20owner&limit=1", from: site)
                #expect(page?.status == .ok)
                #expect(try JSON.parse(`Census.Site Tests`.text(page)) == direct.json)
            }
        }
    }
#endif
