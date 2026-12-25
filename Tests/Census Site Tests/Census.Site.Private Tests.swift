#if Site && MCP && ISO_9075
    import Cardinal
    import Census
    import Census_API
    import Census_Inventory
    import Census_MCP
    import Census_Pages
    import Census_Routing
    import Census_Site
    import Census_Store
    import Census_Test_Support
    import Git
    import Path
    import GitHub_API
    import IETF_RFC_9110
    import JSON
    import Model_Context_Protocol_Server
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    extension `Census.Site Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Private {
            static let open: Census.Repository.ID = "stack/open-plain"
            static let closed: Census.Repository.ID = "stack/hush-mint"
            static let name = "hush-mint"
            static let runner = "stack/quiet-runner"

            static func database() async throws -> SQLite.Database {
                let database = try SQLite.Database()
                let store = Census.Store(database)
                try await store.install()
                let open = Census.Revision.Facts.invented(
                    organization: "stack",
                    name: "open-plain",
                    products: ["Open Plain"],
                    targets: ["Open Plain"],
                    types: ["Plain"]
                )
                let closed = Census.Revision.Facts.invented(
                    organization: "stack",
                    name: "hush-mint",
                    dependencies: [.init("stack/open-plain")!],
                    products: ["Hush Mint"],
                    targets: ["Hush Mint"],
                    types: ["Mint"]
                )
                _ = try await store.ingest(.init(name: "fleet", at: .init(secondsSinceUnixEpoch: 1_000), revisions: [open, closed]))
                _ = try await store.place(
                    .init(
                        owners: ["stack"],
                        placements: [
                            .init(repository: .init("stack/open-plain")!, visibility: .public, archived: false, statement: .init(class: .atom)),
                            .init(repository: .init("stack/hush-mint")!, visibility: .private, archived: false, statement: .init(class: .atom)),
                            .init(repository: .init(Self.runner)!, visibility: .private, archived: false, statement: .init()),
                        ],
                        at: .init(secondsSinceUnixEpoch: 1_000),
                        complete: true
                    )
                )
                _ = try await store.record(
                    .invented(
                        at: 2_000,
                        checks: [(Self.open, .invented(1), .green), (Self.closed, .invented(1), .red)],
                        lint: [(Self.open, .invented(1), .swiftLinter, 1), (Self.closed, .invented(1), .swiftLinter, 3)]
                    )
                )
                _ = try await store.record(
                    .init(
                        kind: .linux,
                        run: "https://invented.example/runs/3",
                        at: .init(secondsSinceUnixEpoch: 3_000),
                        results: [],
                        lint: [],
                        loosenings: [Self.open, Self.closed].map {
                            .init(
                                repository: $0,
                                commit: .invented(3),
                                file: "Tests/Plain Tests/Plain Tests.swift",
                                line: 2,
                                kind: "expectation",
                                test: "holds",
                                named: false,
                                run: "https://invented.example/runs/3",
                                at: .init(secondsSinceUnixEpoch: 3_000)
                            )
                        }
                    )
                )
                _ = try await store.record(
                    .init(
                        kind: .linux,
                        run: "https://github.com/\(Self.runner)/actions/runs/4",
                        at: .init(secondsSinceUnixEpoch: 4_000),
                        results: [],
                        lint: []
                    )
                )
                for repository in [Self.open, Self.closed] {
                    _ = try await store.record(.sited(at: 3_500, repository: repository, head: .invented(1), found: [("forwarder", 2)], findings: 1))
                }
                _ = try await store.derive()
                return database
            }

            static func addresses(_ repository: Census.Repository.ID) -> [String] {
                let pages: [Census.Pages.Page] = [
                    .worklist(nil),
                    .repository(repository, nil),
                    .findings(nil, nil),
                    .runs,
                    .checks(nil, nil, nil),
                    .checks(repository, nil, nil),
                    .checks(nil, nil, .red),
                    .lint(nil, nil),
                    .lint(repository, nil),
                    .rules(nil, nil, nil),
                    .rules(repository, nil, nil),
                    .sweeps(nil, nil, nil),
                    .harness(nil, nil),
                    .loosenings(nil),
                    .loosenings(repository),
                    .traits(repository, nil),
                    .burden(nil, nil),
                    .burden(repository, nil),
                    .counts(nil),
                    .ready(nil),
                    .ready(repository),
                    .placement(nil),
                    .placement("stack"),
                    .thinning(nil, nil),
                    .shapes(nil, nil),
                    .locks(nil, nil),
                    .namesakes(nil, nil),
                    .settled(nil, nil),
                    .roles(nil, nil),
                    .results(repository, nil, nil),
                    .days(repository, nil),
                    .catalogue(nil, nil, .init()),
                    .entry(repository),
                    .interface(repository),
                    .coverage(repository),
                    .comparison(repository, nil),
                    .gaps(repository, nil),
                    .conformances(repository),
                    .unused(repository),
                    .status,
                ]
                let sites = "/repositories/sites.json?repository=" + repository.underlying.split(separator: "/").joined(separator: "%2F")
                return pages.map(\.address) + pages.map(\.copy) + [sites]
            }

            @Test func `no public page, copy or tool names a private repository`() async throws {
                let database = try await Self.database()
                let pages = Census.Pages(database)
                let site = Census.Site(pages: pages)
                var answered = 0
                for address in Self.addresses(Self.open) + Self.addresses(Self.closed) {
                    let answer = await `Census.Site Tests`.get(address, from: site)
                    if answer?.status == .ok { answered += 1 }
                    #expect(!`Census.Site Tests`.text(answer).lowercased().contains(Self.name), "\(address)")
                }
                #expect(answered > 40)
                for address in Self.addresses(Self.closed) where address.contains(Self.name) {
                    #expect(await `Census.Site Tests`.get(address, from: site)?.status != .ok, "\(address)")
                }
                let server = Census.MCP.server(pages, version: "invented")
                let arguments: [JSON] = [
                    .object([]),
                    .object([("repository", .string(Self.open.underlying))]),
                    .object([("repository", .string(Self.closed.underlying))]),
                    .object([("atom", .string(Self.closed.underlying))]),
                    .object([("owner", .string("stack"))]),
                ]
                for tool in server.tools {
                    for argument in arguments {
                        let result = String(describing: await tool.call(argument))
                        #expect(!result.lowercased().contains(Self.name), "\(tool.definition.name) \(argument.serialize())")
                    }
                }
            }

            @Test func `an exception whose issue is in a private repository is named on no public check or result`() async throws {
                let database = try await Self.database()
                let store = Census.Store(database)
                let issue = try #require(Census.Exception.Issue("stack/hush-mint#1"))
                let slug = try #require(GitHub.API.Repository.Slug("stack/open-plain"))
                _ = try await store.state(
                    [(slug, .init(.init(exceptions: [.init(kind: .windows, issue: issue, who: "law")]), naming: [.exceptions]))],
                    at: .init(secondsSinceUnixEpoch: 4_500)
                )
                _ = try await store.issues([(issue, .open)], at: .init(secondsSinceUnixEpoch: 4_600))
                _ = try await store.record(.invented(.windows, at: 4_700, checks: [(Self.open, .invented(1), .excepted)]))
                let pages = Census.Pages(database)
                let checks = try await pages.checks(.init(repository: Self.open, kind: .windows, state: nil))
                #expect(checks.map(\.outcome) == [.doesNotApply])
                #expect(checks.map(\.ground) == [.init(cause: .exception, name: "a private repository is named in it")])
                let results = try await pages.results(.init(repository: Self.open, kind: .windows, limit: nil))
                #expect(results.map(\.ground) == checks.map(\.ground))
            }

            @Test func `the growth of a private repository is on no public page, copy or tool, and the signed-in tool shows it`() async throws {
                let database = try await Self.database()
                let store = Census.Store(database)
                for repository in [Self.open, Self.closed] {
                    for (commit, lines) in [(UInt(1), Cardinal(100)), (2, 200)] {
                        _ = try await store.record(
                            Census.Growth(
                                repository: repository,
                                head: .invented(commit),
                                run: "https://invented.example/runs/5",
                                at: .init(secondsSinceUnixEpoch: 4_000 + Int64(commit)),
                                isJudged: true,
                                allowance: 50,
                                targets: [.init(name: repository == Self.closed ? "Hush Mint" : "Open Plain", lines: lines)],
                                commits: [
                                    .init(id: .invented(2), parents: [.invented(1)], targets: ["Hush Mint", "Open Plain"], issues: []),
                                    .init(id: .invented(1), parents: [], targets: [], issues: []),
                                ]
                            )
                        )
                    }
                }
                let pages = Census.Pages(database)
                let site = Census.Site(pages: pages)
                for address in Self.addresses(Self.open) + Self.addresses(Self.closed) {
                    let answer = `Census.Site Tests`.text(await `Census.Site Tests`.get(address, from: site)).lowercased()
                    #expect(!answer.contains(Self.name) && !answer.contains("hush mint"), "\(address)")
                }
                #expect(try await pages.checks(repository: nil, kind: .growth, state: nil).map(\.repository) == [Self.open])
                let server = Census.MCP.server(pages, version: "invented")
                for tool in server.tools {
                    for argument: JSON in [.object([]), .object([("repository", .string(Self.closed.underlying))]), .object([("kind", .string("growth"))])] {
                        let result = String(describing: await tool.call(argument)).lowercased()
                        #expect(!result.contains(Self.name) && !result.contains("hush mint"), "\(tool.definition.name) \(argument.serialize())")
                    }
                }
                let signed = Census.Pages(database, showing: [.public, .private, .internal])
                let held = try await signed.checks(repository: Self.closed, kind: .growth, state: nil)
                #expect(held.map(\.state) == [.red])
                #expect(held.first?.detail.hasPrefix("Hush Mint grew from 100 to 200 lines") == true)
            }

            @Test func `the requests of a private repository's server are on no public page, copy or tool, and an open one's are`() async throws {
                let database = try await Self.database()
                let at = Time.Instant(secondsSinceUnixEpoch: 4_000)
                for repository in [Self.open, Self.closed] {
                    _ = try await Census.Store(database).record(
                        Census.Requests(
                            repository: repository,
                            head: .invented(1),
                            run: "https://invented.example/runs/6",
                            at: at,
                            budget: 100,
                            measured: [
                                .init(
                                    repository: repository,
                                    head: .invented(1),
                                    target: repository == Self.closed ? "Hush Mint" : "Open Plain",
                                    call: "GET /",
                                    size: 1024,
                                    small: .init(calls: 1, bytes: 1_000),
                                    large: .init(calls: 1, bytes: 9_000),
                                    budget: 100,
                                    run: "https://invented.example/runs/6",
                                    at: at
                                )
                            ],
                            unmade: []
                        )
                    )
                }
                let pages = Census.Pages(database)
                #expect(try await pages.counts(repository: nil).requests.map(\.repository) == [Self.open])
                let site = Census.Site(pages: pages)
                for address in Self.addresses(Self.open) + Self.addresses(Self.closed) {
                    let answer = `Census.Site Tests`.text(await `Census.Site Tests`.get(address, from: site)).lowercased()
                    #expect(!answer.contains(Self.name) && !answer.contains("hush mint"), "\(address)")
                }
                let page = `Census.Site Tests`.text(await `Census.Site Tests`.get(Census.Pages.Page.counts(Self.open).address, from: site))
                #expect(page.contains("1 requests measured at two sizes: 1 grow more than linearly, 1 over their budget."))
                let server = Census.MCP.server(pages, version: "invented")
                for tool in server.tools {
                    let result = String(describing: await tool.call(.object([]))).lowercased()
                    #expect(!result.contains(Self.name) && !result.contains("hush mint"), "\(tool.definition.name)")
                }
                let signed = Census.Pages(database, showing: [.public, .private, .internal])
                #expect(try await signed.counts(repository: Self.closed).requests.map(\.exceeds) == [true])
            }

            @Test func `a private repository posted from a local sweep is in the signed-in thinning answer and in no public one`() async throws {
                let database = try await Self.database()
                let store = Census.Store(database)
                let posted: Census.Repository.ID = "stack/hush-mint-host"
                let slug = try #require(GitHub.API.Repository.Slug(posted.underlying))
                _ = try await store.place(
                    .init(
                        owners: ["stack"],
                        placements: [.init(repository: slug, visibility: .private, archived: false, statement: .init(class: .host))],
                        at: .init(secondsSinceUnixEpoch: 4_100),
                        complete: false
                    )
                )
                let facts = Census.Revision.Facts.invented(
                    organization: "stack",
                    name: "hush-mint-host",
                    class: .host,
                    products: ["Hush Mint Host"],
                    targets: ["Hush Mint Host", "Hush Mint Server"],
                    types: ["Host"]
                )
                _ = try await store.ingest(.init(name: "fleet", at: .init(secondsSinceUnixEpoch: 4_200), revisions: [facts]), joining: .latest)
                _ = try await store.derive()
                let signed = Census.Pages(database, showing: [.public, .private, .internal])
                #expect(try await signed.thinning(run: nil, repository: nil).repositories.map(\.repository) == [posted])
                #expect(try await signed.thinning(run: nil, repository: posted).repositories.map(\.signal) == ["heavy host"])
                #expect(try await `Census.Site Tests`.tool("census_thinning", of: signed).contains(Self.name))
                let pages = Census.Pages(database)
                #expect(try await pages.thinning(run: nil, repository: nil).repositories.isEmpty)
                let site = Census.Site(pages: pages)
                for address in Self.addresses(Self.open) + Self.addresses(posted) {
                    let answer = `Census.Site Tests`.text(await `Census.Site Tests`.get(address, from: site)).lowercased()
                    #expect(!answer.contains(Self.name) && !answer.contains("hush mint"), "\(address)")
                }
                let server = Census.MCP.server(pages, version: "invented")
                for tool in server.tools {
                    for argument: JSON in [.object([]), .object([("repository", .string(posted.underlying))])] {
                        let result = String(describing: await tool.call(argument)).lowercased()
                        #expect(!result.contains(Self.name) && !result.contains("hush mint"), "\(tool.definition.name) \(argument.serialize())")
                    }
                }
            }

            @Test func `a sweep that ran in a private repository is on no public page`() async throws {
                let database = try await Self.database()
                let site = Census.Site(pages: Census.Pages(database))
                for page in [Census.Pages.Page.sweeps(nil, nil, nil), .sweeps(.linux, nil, nil)] {
                    for address in [page.address, page.copy] {
                        let answer = await `Census.Site Tests`.get(address, from: site)
                        #expect(answer?.status == .ok, "\(address)")
                        #expect(!`Census.Site Tests`.text(answer).contains("quiet-runner"), "\(address)")
                    }
                }
                let all = Census.Site(pages: Census.Pages(database, showing: [.public, .private, .internal]))
                let copy = `Census.Site Tests`.text(await `Census.Site Tests`.get(Census.Pages.Page.sweeps(nil, nil, nil).copy, from: all))
                #expect(copy.contains("quiet-runner"))
            }

            @Test func `a public package's page neither counts nor names a private user`() async throws {
                let database = try await Self.database()
                let pages = Census.Pages(database)
                let entry = try await pages.entry(repository: Self.open)
                #expect(entry.taken.isEmpty)
                let all = try await Census.Pages(database, showing: [.public, .private, .internal]).entry(repository: Self.open)
                #expect(all.taken == [Self.closed])
                let site = Census.Site(pages: pages)
                for address in [Census.Pages.Page.entry(Self.open).address, Census.Pages.Page.entry(Self.open).copy] {
                    let page = `Census.Site Tests`.text(await `Census.Site Tests`.get(address, from: site))
                    #expect(page.contains("open-plain"))
                    #expect(!page.lowercased().contains(Self.name))
                }
                #expect(Int(clamping: try await pages.status().packages) == 1)
                #expect(try await pages.checks(repository: nil, kind: nil, state: nil).map(\.repository) == [Self.open])
            }

            @Test func `what is found of a public repository names no private one`() async throws {
                let closed: Census.Repository.ID = "stack/alpha-beta"
                let (_, pages) = try await `Census.Site Tests`.site(hiding: [closed])
                let ready = try await pages.ready(repository: "stack/alpha")
                #expect(ready.flatMap(\.missing).contains("package cycle: a private repository is named in it"), "\(ready)")
                let findings = try await pages.findings(run: nil, rule: nil).json.serialize()
                #expect(findings.contains("stack/alpha-delta"))
                #expect(!findings.contains(closed.underlying) && !ready.json.serialize().contains(closed.underlying))
            }

            @Test func `the signed-in checks tool answers a private repository's red check`() async throws {
                let database = try await Self.database()
                let signed = Census.Pages(database, showing: [.public, .private, .internal])
                let checks = try await signed.checks(repository: Self.closed, kind: nil, state: nil)
                #expect(checks.map(\.state) == [.red])
                let asked: [(String, JSON)] = [("repository", .string(Self.closed.underlying))]
                let result = try await `Census.Site Tests`.tool("census_checks", asked, of: signed)
                #expect(result == checks.json.serialize())
                #expect(result.contains(Self.name) && result.contains("red"))
                let shown = try await `Census.Site Tests`.tool("census_checks", asked, of: Census.Pages(database))
                #expect(shown.contains("not held by the census"))
            }
        }
    }
#endif
