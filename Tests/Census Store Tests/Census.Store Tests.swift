#if Store && Rules
    import Cardinal
    import Census
    import Census_SQL
    @testable import Census_Store
    import Census_Test_Support
    import Git
    import ISO_9075_3
    import GitHub_API
    import Package
    import Package_Manager_Model
    import Path
    import SQL
    import SQL_Macros
    import SQLite
    import SQLite_SQL
    import Tagged
    import Testing
    import Text
    import Time
    import Version

    @Suite(.timeLimit(.minutes(1))) struct `Census.Store Tests` {
        @Test func `the store and its rules keep their laws on SQLite`() async throws {
            let violations = try await Census.Laws.violations(of: try SQLite.Database())
            #expect(violations == [])
        }

        @Test func `a store that migrates to findings held once answers as before, on SQLite`() async throws {
            #expect(try await Census.Laws.found(migrating: try SQLite.Database()) == [])
        }

        @Test func `a store that migrates to files held once keeps its mentions, on SQLite`() async throws {
            #expect(try await Census.Laws.mentioned(migrating: try SQLite.Database()) == [])
        }

        @Test func `a finding goes with the last run that has it, on SQLite`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            #expect(try await Census.Laws.found(pruning: database) == [])
        }

        @Test func `the removal of superseded results keeps what the loop it replaced kept, on SQLite`() async throws {
            #expect(try await Census.Laws.retaining(on: try SQLite.Database()) == [])
        }

        @Test func `the rules of the use graph find their right cases and leave the wrong ones, on SQLite`() async throws {
            #expect(try await Census.Laws.usage(on: try SQLite.Database()) == [])
        }

        @Test func `an unreached declaration is deleted only where every user is known, on SQLite`() async throws {
            #expect(try await Census.Laws.unreached(on: try SQLite.Database()) == [])
        }

        @Test func `a result passes only with evidence, on SQLite`() async throws {
            #expect(try await Census.Laws.evidence(on: try SQLite.Database()) == [])
        }

        @Test func `readiness follows the exact inputs of each result, on SQLite`() async throws {
            #expect(try await Census.Laws.standing(on: try SQLite.Database()) == [])
        }

        @Test func `the present compiler, machine and check are stated, and each wait has its cause, on SQLite`() async throws {
            let violations = try await Census.Laws.settings(on: try SQLite.Database())
            #expect(violations == [])
        }

        @Test func `a fork's baseline stands beside its current head`() async throws {
            #expect(try await Census.Laws.comparison(on: try SQLite.Database()) == [])
        }

        @Test func `a fork's speed stands beside its original's, and its gaps are ranked, on SQLite`() async throws {
            #expect(try await Census.Laws.speed(on: try SQLite.Database()) == [])
        }

        @Test func `the later documents of a package are found, answered and found again, on SQLite`() async throws {
            #expect(try await Census.Laws.later(on: try SQLite.Database()) == [])
        }

        @Test func `a sweep's signals follow from its kind's results, on SQLite`() async throws {
            #expect(try await Census.Laws.signalling(on: try SQLite.Database()) == [])
        }

        @Test func `the store keeps the laws of a sweep's plan on SQLite`() async throws {
            #expect(try await Census.Laws.plans(on: try SQLite.Database()) == [])
        }

        @Test func `a repository renamed after it was stated is stated under its new name and keeps one row, on SQLite`() async throws {
            let violations = try await Census.Laws.renames(on: try SQLite.Database())
            #expect(violations == [])
        }

        @Test func `every table that a rename moves has the columns that are asked of it, on SQLite`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let renamed = [Census.Query.Following.Renamed(current: "stack/new", spelled: "stack/New", former: ["stack/old"])]
            try await database.write { connection throws(ISO.`9075`.`3`.Error) in
                for table in Census.Query.Following.Table.all {
                    let moving = Census.Query.Following.Moving(table: table, renamed: renamed)
                    try moving.run(connection)
                    try moving.remove("stack/old", held: "stack/new", connection)
                }
            }
        }

        @Test func `a repository that leaves the inventory leaves its lint counts, on SQLite`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let kept = GitHub.API.Repository.Slug(owner: "invented", name: "Kept")
            let moved = GitHub.API.Repository.Slug(owner: "invented", name: "moved")
            let placed = [kept, moved].map { Census.Placement(repository: $0, visibility: .public, archived: false) }
            _ = try await store.place(.init(owners: ["invented"], placements: placed, at: .init(secondsSinceUnixEpoch: 1), complete: true))
            let lint: [(Census.Repository.ID, Git.Object.ID, Census.Lint.Tool, Cardinal)] = ["invented/kept", "invented/moved"].map {
                (Census.Repository.ID($0), .invented(1), .swiftLinter, 3)
            }
            _ = try await store.record(.invented(.linux, at: 10, checks: [], lint: lint))
            #expect(try await store.lint().map(\.repository.underlying).sorted() == ["invented/kept", "invented/moved"])
            _ = try await store.place(.init(owners: ["invented"], placements: [placed[0]], at: .init(secondsSinceUnixEpoch: 20), complete: true))
            #expect(try await store.lint().map(\.repository.underlying) == ["invented/kept"])
        }

        @Test func `a built sweep keeps when it started`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            try await Census.Laws.Instance.fill(database)
            let built = try await Census.Store(database).built(kind: .linux)
            #expect(!built.isEmpty)
            #expect(built.allSatisfy { sweep in sweep.started.map { $0.seconds < sweep.at.seconds } == true })
        }

        @Test func `a list of sweeps sums each sweep's runner and wait seconds, as the sweep read alone does`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            let jobs: [Census.Sweep.Job] = [
                .init(name: "a", queued: at(100), started: at(130), completed: at(730), conclusion: "success"),
                .init(name: "b", queued: at(100), started: at(160), completed: at(460), conclusion: "success"),
                .init(name: "c", conclusion: "cancelled"),
            ]
            let timed = Census.Sweep.invented(.linux, at: 1_000, checks: [])
            _ = try await store.record(
                Census.Sweep(kind: timed.kind, run: timed.run, at: timed.at, jobs: jobs, results: [], lint: [])
            )
            let untimed = Census.Sweep.invented(.linux, at: 2_000, checks: [])
            _ = try await store.record(
                Census.Sweep(kind: untimed.kind, run: untimed.run, at: untimed.at, jobs: [jobs[2]], results: [], lint: [])
            )
            _ = try await store.record(Census.Sweep.invented(.linux, at: 3_000, checks: []))
            let listed = try await store.sweeps(limit: 5)
            #expect(listed.map(\.ran) == [nil, 0, 900])
            #expect(listed.map(\.waited) == [nil, 0, 90])
            let alone = try await store.sweeps(sweep: listed[2].id)
            #expect(alone.map(\.ran) == [900] && alone.map(\.waited) == [90])
            #expect(alone.first?.jobs.count == 3)
            #expect(try await store.sweeps(limit: 1).map(\.id) == [listed[0].id])
        }

        @Test func `an excepted check passes only with an exception whose issue is open, on SQLite`() async throws {
            #expect(try await Census.Laws.exceptions(on: try SQLite.Database()) == [])
        }

        @Test func `a repository that leaves the public listing is private`() async throws {
            #expect(try await Census.Laws.publicity(on: try SQLite.Database()) == [])
        }

        @Test func `an event of one repository changes that repository alone, however often, late or out of order it arrives`() async throws {
            #expect(try await Census.Laws.noticed(on: try SQLite.Database()) == [])
        }

        @Test func `a repository without a package misses no check, on SQLite`() async throws {
            #expect(try await Census.Laws.packages(on: try SQLite.Database()) == [])
        }

        @Test func `a check census decides counts only while its made-up package fails, on SQLite`() async throws {
            #expect(try await Census.Laws.controls(on: try SQLite.Database()) == [])
        }

        @Test func `a lint finding makes a repository red only once it was at zero, on SQLite`() async throws {
            #expect(try await Census.Laws.lint(on: try SQLite.Database()) == [])
        }

        @Test func `the measures give heights, hold verdicts and turn a repository red only after zero, on SQLite`() async throws {
            #expect(try await Census.Laws.measures(on: try SQLite.Database()) == [])
        }

        @Test func `a sweep's sites replace a repository's sites, are kept without the key, and are read in pages, on SQLite`() async throws {
            #expect(try await Census.Laws.sites(on: try SQLite.Database()) == [])
        }

        @Test func `the allocation counts are listed in pages, with their totals and what is left, on SQLite`() async throws {
            #expect(try await Census.Laws.listed(on: try SQLite.Database()) == [])
        }

        @Test func `a server's requests are held with their budget, apart from a library's calls, on SQLite`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            #expect(try await Census.Laws.requested(on: database) == [])
        }

        @Test func `the sweep post's reads and the sites stay their size, on SQLite`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            #expect(try await Census.Laws.growth(on: database) == [])
        }

        @Test func `a state asks the newest check, also where two heads were checked at one time`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            _ = try await store.record(
                .invented(.linux, at: 100, checks: [("stack/alpha", .invented(1), .red), ("stack/alpha", .invented(2), .green)])
            )
            #expect(try await store.checks(repository: "stack/alpha").map(\.state) == [.green])
            #expect(try await store.checks(repository: "stack/alpha", state: .green).map(\.head) == [.invented(2)])
            #expect(try await store.checks(repository: "stack/alpha", state: .red) == [])
        }

        @Test func `two heads counted at one time have one newest lint count, and a comparison takes its value and its head from that one`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let slug = try #require(GitHub.API.Repository.Slug("stack/alpha"))
            _ = try await store.state(
                [(slug, .init(stating: .init(baselines: [.init(commit: .invented(9))])))],
                placing: [.init(repository: slug, visibility: .public, archived: false)],
                at: .init(secondsSinceUnixEpoch: 1)
            )
            _ = try await store.record(
                .invented(
                    at: 100,
                    checks: [],
                    lint: [("stack/alpha", .invented(1), .swiftLinter, 5), ("stack/alpha", .invented(2), .swiftLinter, 3)]
                )
            )
            #expect(try await store.lint(repository: "stack/alpha").map(\.head) == [.invented(2)])
            let compared = try await store.comparison(repository: "stack/alpha")?.measures.first { $0.metric == .findings }
            #expect(compared?.after == 3)
            #expect(compared?.head == .invented(2))
        }

        @Test func `lint counts come by repository, and in it by the order of the tools`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            _ = try await store.record(
                .invented(
                    at: 100,
                    checks: [],
                    lint: [
                        ("stack/beta", .invented(1), .swiftFormat, 1), ("stack/beta", .invented(1), .swiftLinter, 1),
                        ("stack/alpha", .invented(1), .swiftlint, 1), ("stack/alpha", .invented(1), .swiftFormat, 1),
                        ("stack/alpha", .invented(1), .swiftLinter, 1),
                    ]
                )
            )
            let lint = try await store.lint()
            #expect(lint.map(\.repository) == ["stack/alpha", "stack/alpha", "stack/alpha", "stack/beta", "stack/beta"])
            #expect(lint.map(\.tool) == [.swiftLinter, .swiftFormat, .swiftlint, .swiftLinter, .swiftFormat])
        }

        @Test func `a red check with several failing tests reads back each issue line in full`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let issues = (1...3).map { "✘ Test `case \($0)`() recorded an issue at Parser Tests.swift:\($0):9: " + Swift.String(repeating: "x", count: 700) }
            let detail = "failed (3): `case 1`(), `case 2`(), `case 3`()\nissues:\n" + issues.joined(separator: "\n")
            let at = Time.Instant(secondsSinceUnixEpoch: 100)
            let run = "https://invented.example/runs/100"
            let result = Census.Result(repository: "stack/alpha", head: .invented(1), kind: .linux, state: .red, detail: detail, run: run, at: at)
            _ = try await store.record(Census.Sweep(kind: .linux, run: run, at: at, results: [result], lint: []))
            let checks = try await store.checks(repository: "stack/alpha")
            #expect(checks.map(\.detail) == [detail])
        }

        @Test func `a check is asked of a head once, and a later asking takes its place`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            _ = try await store.ingest(Census.Run.Reading.sound)
            let (repository, read) = try #require(try await store.heads().min { $0.key.underlying < $1.key.underlying })
            let head = try #require(Git.Object.ID(rawValue: read))
            let asked = Census.Check.Request(repository: repository, head: head, kind: .macos, at: .init(secondsSinceUnixEpoch: 200))
            #expect(try await store.request([asked, asked]) == 1)
            #expect(try await store.request([asked]) == 0)
            #expect(try await store.requests() == [asked])
            let later = Census.Check.Request(repository: repository, head: head, kind: .macos, at: .init(secondsSinceUnixEpoch: 300))
            #expect(try await store.request([later]) == 1)
            #expect(try await store.requests() == [later])
        }

        @Test func `the organization of a repository and a fork's proof and differences are kept`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let fork = GitHub.API.Repository.Slug(owner: "invented-forks", name: "outside-alpha")
            let stated = Census.Repository.Statement(
                class: .fork,
                upstream: "https://github.com/outside/alpha",
                matches: "1.0.0",
                organization: "invented-forks",
                proof: .init(tests: 12, passing: 11),
                differences: ["`first` does not exist, by its reason.", "The floor is Swift 6.4."],
                fallbacks: ["fallback `Box.parse`: a text in UTF-16, stack/box#7"]
            )
            let placed = Census.Placement(repository: fork, visibility: .public, archived: false)
            #expect(try await store.state([(fork, stated)], placing: [placed], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            let held = try await store.placements()
            #expect(held.map(\.statement) == [stated])
            let none = Census.Repository.Statement(class: .fork, differences: [])
            #expect(try await store.state([(fork, none)], at: .init(secondsSinceUnixEpoch: 3)) == .success(1))
            #expect(try await store.placements().map(\.statement) == [none])
        }

        @Test func `a platform package keeps its layer, and only a change that names the layer as none makes it none`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let posix = GitHub.API.Repository.Slug(owner: "invented", name: "posix")
            let stated = Census.Repository.Statement(class: .standard, organization: "invented", layer: .retry)
            let placed = Census.Placement(repository: posix, visibility: .public, archived: false)
            #expect(try await store.state([(posix, stated)], placing: [placed], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            #expect(try await store.placements().map(\.statement.layer) == [.retry])
            let classing = Census.Repository.Statement.Change(.init(class: .standard), naming: [.class])
            #expect(try await store.state([(posix, classing)], at: .init(secondsSinceUnixEpoch: 2)) == .success(1))
            #expect(try await store.placements().map(\.statement.layer) == [.retry])
            let clearing = Census.Repository.Statement.Change(.init(), naming: [.layer])
            #expect(try await store.state([(posix, clearing)], at: .init(secondsSinceUnixEpoch: 3)) == .success(1))
            #expect(try await store.placements().map(\.statement) == [.init(class: .standard, organization: "invented")])
        }

        @Test func `a change that names only platforms keeps the class that was stated`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let placed = Census.Placement(repository: alpha, visibility: .public, archived: false)
            let classing = Census.Repository.Statement.Change(.init(class: .standard), naming: [.class])
            #expect(try await store.state([(alpha, classing)], placing: [.init(placed)], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            let platforms = Census.Repository.Statement.Change(.init(platforms: ["linux"]), naming: [.platforms])
            #expect(try await store.state([(alpha, platforms)], at: .init(secondsSinceUnixEpoch: 2)) == .success(1))
            #expect(try await store.placements().map(\.statement) == [.init(class: .standard, platforms: ["linux"])])
        }

        @Test func `a change that names the class with no value clears it and keeps the rest`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let placed = Census.Placement(repository: alpha, visibility: .public, archived: false)
            let stated = Census.Repository.Statement(class: .standard, platforms: ["linux"])
            #expect(try await store.state([(alpha, stated)], placing: [placed], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            let clearing = Census.Repository.Statement.Change(.init(), naming: [.class])
            #expect(try await store.state([(alpha, clearing)], at: .init(secondsSinceUnixEpoch: 2)) == .success(1))
            #expect(try await store.placements().map(\.statement) == [.init(platforms: ["linux"])])
        }

        @Test func `a listing that states only some fields keeps every other stated field`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let stated = Census.Repository.Statement(class: .standard, readme: "D", platforms: ["apple", "linux"], embeddedTarget: "Alpha", role: "typed statements")
            let placed = Census.Placement(repository: alpha, visibility: .public, archived: false)
            #expect(try await store.state([(alpha, stated)], placing: [placed], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            let read = Census.Placement(repository: alpha, visibility: .public, archived: false, statement: .init(readme: "E"))
            _ = try await store.place(.init(owners: ["invented"], placements: [read], at: .init(secondsSinceUnixEpoch: 2), complete: true))
            let expected = Census.Repository.Statement(class: .standard, readme: "E", platforms: ["apple", "linux"], embeddedTarget: "Alpha", role: "typed statements")
            #expect(try await store.placements().map(\.statement) == [expected])
        }

        @Test func `a listing keeps what the inventory states, and only a complete one removes a repository`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let beta = GitHub.API.Repository.Slug(owner: "invented", name: "beta")
            let stated = Census.Repository.Statement(class: .standard, readme: "E", platforms: ["apple", "linux"], embeddedTarget: "Alpha")
            let placed = Census.Placement(repository: alpha, visibility: .public, archived: false, description: "First description.")
            #expect(try await store.state([(alpha, stated)], at: .init(secondsSinceUnixEpoch: 1)) == .failure(.init(unplaced: ["invented/alpha"])))
            #expect(try await store.state([(alpha, stated)], placing: [placed], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            let archived = Census.Placement(repository: alpha, visibility: .public, archived: true, description: "Updated description.")
            let hidden = Census.Placement(repository: beta, visibility: .private, archived: false)
            _ = try await store.place(.init(owners: ["invented"], placements: [archived, hidden], at: .init(secondsSinceUnixEpoch: 2), complete: true))
            #expect(try await store.placements() == [.init(repository: alpha, visibility: .public, archived: true, description: "Updated description.", statement: stated), hidden])
            _ = try await store.place(.init(owners: ["invented"], placements: [archived], at: .init(secondsSinceUnixEpoch: 3), complete: false))
            #expect(try await store.placements().map(\.repository) == [alpha, beta])
            _ = try await store.place(.init(owners: ["invented"], placements: [hidden], at: .init(secondsSinceUnixEpoch: 4), complete: true))
            #expect(try await store.placements() == [hidden])
            let moved = Census.Placement(repository: .init(owner: "elsewhere", name: "beta"), visibility: .private, archived: true)
            _ = try await store.state([(beta, .init(class: .product))], at: .init(secondsSinceUnixEpoch: 5))
            _ = try await store.place(.init(owners: ["invented", "elsewhere"], placements: [moved], at: .init(secondsSinceUnixEpoch: 6), complete: true))
            #expect(try await store.placements().map(\.statement) == [.init(class: .product)])
        }

        @Test func `a repository that leaves a listing is hidden, and its statement returns when it is listed again`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let beta = GitHub.API.Repository.Slug(owner: "invented", name: "beta")
            let issue = try #require(Census.Exception.Issue("invented/alpha#7"))
            let former = GitHub.API.Repository.Slug(owner: "invented", name: "old-alpha")
            var stated = Census.Repository.Statement(
                class: .standard,
                platforms: ["linux"],
                role: "typed statements",
                exceptions: [.init(kind: .windows, issue: issue, who: "law", at: .init(secondsSinceUnixEpoch: 1))]
            )
            let placed = [alpha, beta].map { Census.Placement(repository: $0, visibility: .public, archived: false) }
            let first = [Census.Placement(repository: former, visibility: .public, archived: false), placed[1]]
            #expect(try await store.state([(former, stated), (beta, .init(class: .product))], placing: first, at: .init(secondsSinceUnixEpoch: 1)) == .success(2))
            let renaming = [Census.Placement.Rename(of: former, to: alpha)]
            #expect(try await store.state([(alpha, Census.Repository.Statement.Change(.init(), naming: []))], renaming: renaming, at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            stated.former = ["invented/old-alpha"]
            #expect(try await store.placements().map(\.statement) == [stated, .init(class: .product)])
            _ = try await store.place(.init(owners: [], placements: [], at: .init(secondsSinceUnixEpoch: 2), complete: true, gone: ["invented"]))
            #expect(try await store.placements().isEmpty)
            _ = try await store.place(.init(owners: ["invented"], placements: placed, at: .init(secondsSinceUnixEpoch: 3), complete: true))
            #expect(try await store.placements().map(\.statement) == [stated, .init(class: .product)])
            _ = try await store.place(.init(owners: ["invented"], placements: [placed[1]], at: .init(secondsSinceUnixEpoch: 4), complete: true))
            #expect(try await store.placements().map(\.repository) == [beta])
            #expect(try await store.state([(alpha, .init(role: "again"))], at: .init(secondsSinceUnixEpoch: 5)) == .failure(.init(unplaced: ["invented/alpha"])))
            let change = Census.Repository.Statement.Change(.init(role: "again"), naming: [.role])
            #expect(try await store.state([(alpha, change)], placing: [.init(placed[0])], at: .init(secondsSinceUnixEpoch: 6)) == .success(1))
            var again = stated
            again.role = "again"
            #expect(try await store.placements().map(\.statement) == [again, .init(class: .product)])
        }

        @Test func `a repository renamed before formerly is stated keeps its statement under the new name`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let former = GitHub.API.Repository.Slug(owner: "invented", name: "old-alpha")
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let placed = Census.Placement(repository: former, visibility: .public, archived: false)
            let stated = Census.Repository.Statement(class: .standard, platforms: ["linux"])
            #expect(try await store.state([(former, stated)], placing: [placed], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            let listed = Census.Placement(repository: alpha, visibility: .public, archived: false, statement: .init(readme: "D"))
            _ = try await store.place(.init(owners: ["invented"], placements: [listed], at: .init(secondsSinceUnixEpoch: 2), complete: false))
            let renaming = [Census.Placement.Rename(of: former, to: alpha)]
            let none = Census.Repository.Statement.Change(.init(), naming: [])
            #expect(try await store.state([(alpha, none)], renaming: renaming, at: .init(secondsSinceUnixEpoch: 3)) == .success(1))
            let expected = Census.Repository.Statement(class: .standard, readme: "D", platforms: ["linux"], former: ["invented/old-alpha"])
            #expect(try await store.placements().map(\.repository) == [alpha])
            #expect(try await store.placements().map(\.statement) == [expected])
        }

        @Test func `a repository moved to another owner keeps its statement when the listing states its README family`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let placed = Census.Placement(repository: alpha, visibility: .public, archived: false)
            let stated = Census.Repository.Statement(class: .standard, platforms: ["apple", "linux"])
            #expect(try await store.state([(alpha, stated)], placing: [placed], at: .init(secondsSinceUnixEpoch: 1)) == .success(1))
            let moved = Census.Placement(repository: .init(owner: "elsewhere", name: "alpha"), visibility: .public, archived: false, statement: .init(readme: "D"))
            _ = try await store.place(.init(owners: ["invented", "elsewhere"], placements: [moved], at: .init(secondsSinceUnixEpoch: 2), complete: true))
            #expect(try await store.placements().map(\.statement) == [.init(class: .standard, readme: "D", platforms: ["apple", "linux"])])
        }

        @Test func `a repository renamed within its owner is known by GitHub's number and keeps its statement`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let beta = GitHub.API.Repository.Slug(owner: "invented", name: "beta")
            let first = Census.Placement(repository: alpha, visibility: .public, archived: false, id: 5)
            _ = try await store.place(.init(owners: ["invented"], placements: [first], at: .init(secondsSinceUnixEpoch: 1), complete: true))
            #expect(try await store.state([(alpha, Census.Repository.Statement(class: .standard))], at: .init(secondsSinceUnixEpoch: 2)) == .success(1))
            let renamed = Census.Placement(repository: beta, visibility: .public, archived: false, id: 5)
            _ = try await store.place(.init(owners: ["invented"], placements: [renamed], at: .init(secondsSinceUnixEpoch: 3), complete: true))
            let held = try await store.placements()
            #expect(held.map(\.repository) == [beta])
            #expect(held.map(\.statement) == [.init(class: .standard, former: ["invented/alpha"])])
            #expect(held.map(\.id) == [5])
        }

        @Test func `a held row this version cannot read refuses every write and stays as it is`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            let alpha = GitHub.API.Repository.Slug(owner: "invented", name: "alpha")
            let beta = GitHub.API.Repository.Slug(owner: "invented", name: "beta")
            let placed = [alpha, beta].map { Census.Placement(repository: $0, visibility: .public, archived: false) }
            let stated = Census.Repository.Statement(class: .standard, platforms: ["linux"])
            #expect(try await store.state([(alpha, stated), (beta, stated)], placing: placed, at: .init(secondsSinceUnixEpoch: 1)) == .success(2))
            try await database.write { connection in
                try #sql(#"UPDATE "placements" SET "class" = 'renamed-class' WHERE "name" = 'alpha'"#, as: Void.self).execute(connection)
                try #sql(
                    #"UPDATE "placements" SET "exceptions" = '[{"kind":"renamed-kind","issue":"invented/beta#1","who":"law","at":1}]' WHERE "name" = 'beta'"#,
                    as: Void.self
                )
                .execute(connection)
            }
            func held() async throws -> [Census.Placement.Record] {
                try await database.read { connection in try Census.Placement.Record.fetch.all(connection) }
            }
            let before = try await held()
            let refusal = Census.Repository.Statement.Refusal(unreadable: ["invented/alpha", "invented/beta"])
            #expect(try await store.place(.init(owners: ["invented"], placements: placed, at: .init(secondsSinceUnixEpoch: 2), complete: true)) == .failure(refusal))
            #expect(try await store.state([(alpha, Census.Repository.Statement(role: "kept"))], at: .init(secondsSinceUnixEpoch: 3)) == .failure(refusal))
            #expect(try await held() == before)
        }

        @Test func `a revision takes its class from the inventory when it is stored, and again when the inventory changes`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            var reading = Census.Run.Reading.sound
            for index in reading.revisions.indices { reading.revisions[index].class = nil }
            let first = try #require(reading.revisions.first).revision.repository.id
            let slug = try #require(GitHub.API.Repository.Slug(first.underlying))
            let placed = Census.Placement(repository: slug, visibility: .public, archived: false)
            _ = try await store.state([(slug, .init(class: .standard))], placing: [placed], at: .init(secondsSinceUnixEpoch: 1))
            _ = try await store.ingest(reading)
            func stored() async throws -> [Swift.String?] {
                try await database.read { connection in
                    try #sql(
                        """
                        SELECT "class" FROM "repositoryRevisions" WHERE "repository" = \(bind: first.underlying)
                        """,
                        as: Swift.String?.self
                    )
                    .fetch.all(connection)
                }
            }
            #expect(try await stored() == ["standard"])
            _ = try await store.state([(slug, .init(class: .extensions))], at: .init(secondsSinceUnixEpoch: 2))
            #expect(try await stored() == ["extensions"])
            _ = try await store.state([(slug, .init())], at: .init(secondsSinceUnixEpoch: 3))
            #expect(try await stored() == [nil])
        }

        @Test func `two revisions of one repository in a reading are both stored`() async throws {
            let store = Census.Store(try SQLite.Database())
            try await store.install()
            let reading = Census.Run.Reading(
                name: "both",
                at: .init(secondsSinceUnixEpoch: 0),
                revisions: [Census.Run.Reading.sound.revisions[0], Census.Run.Reading.unsound.revisions[0]]
            )
            #expect(try await store.ingest(reading) == .init(run: 1, stored: 2, known: 0))
            #expect(try await store.ingest(reading) == .init(run: 2, stored: 0, known: 2))
            #expect(try await store.runs() == [.init(id: 1, name: "both", at: .init(secondsSinceUnixEpoch: 0)), .init(id: 2, name: "both", at: .init(secondsSinceUnixEpoch: 0))])
        }

        @Test func `a list is stored as a JSON array, which keeps a comma or a newline its items hold`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            var reading = Census.Run.Reading.sound
            reading.revisions[0].products.append(
                .init(package: "invented/swift-alpha", name: "Listed", targets: ["Alpha, Beta", "Gamma\nDelta"])
            )
            _ = try await store.ingest(reading)
            let rows = try await database.read { connection in
                try Census.Product.Record.where { $0.name.eq("Listed") }.fetch.all(connection)
            }
            #expect(rows.map(\.targets) == [#"["Alpha, Beta","Gamma\nDelta"]"#])
        }

        @Test func `of a revision's sources the store keeps its public declarations and each target's public members`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            var reading = Census.Run.Reading.sound
            var facts = reading.revisions[0]
            let target = try #require(facts.targets.first)
            facts.declarations.append(
                .init(package: target.package, target: target.name, path: "Hidden", access: .internal, file: "Sources/Hidden.swift")
            )
            for access in [Census.Access.public, .public, .internal] {
                facts.members.append(
                    .init(package: target.package, target: target.name, owner: "Alpha", name: "member", access: access, file: "Sources/Alpha.swift")
                )
            }
            reading.revisions[0] = facts
            _ = try await store.ingest(reading)
            let (paths, counts) = try await database.read { connection in
                (
                    try Census.Declaration.Record
                        .where { $0.package.eq(target.package.underlying) && $0.target.eq(target.name.underlying) }
                        .fetch.all(connection).map(\.path),
                    try Census.Target.Record
                        .where { $0.package.eq(target.package.underlying) && $0.name.eq(target.name.underlying) }
                        .fetch.all(connection).map(\.members)
                )
            }
            let mine = { (package: Census.Package.ID, name: Package.Target.Name) in package == target.package && name == target.name }
            let declared = facts.declarations.filter { mine($0.package, $0.target) && $0.access == .public }
            #expect(paths.sorted() == declared.map(\.path.description).sorted())
            #expect(!paths.contains("Hidden"))
            #expect(counts == [facts.members.filter { mine($0.package, $0.target) && $0.access == .public }.count])
        }

        @Test func `a revision read by another reader version is read again`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            let sound = Census.Run.Reading.sound
            let count = Cardinal(UInt(sound.revisions.count))
            #expect(try await store.ingest(sound) == .init(run: 1, stored: count, known: 0))
            try await database.write { connection in
                try #sql(#"UPDATE "repositoryRevisions" SET "reader" = "reader" - 1"#, as: Void.self).execute(connection)
            }
            #expect(try await store.ingest(sound) == .init(run: 2, stored: count, known: 0))
            #expect(try await store.ingest(sound) == .init(run: 3, stored: 0, known: count))
        }
    }
#endif
