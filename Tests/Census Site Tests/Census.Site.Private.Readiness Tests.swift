#if Site && MCP && ISO_9075
    import Census
    import Census_MCP
    @testable import Census_Pages
    import Census_Site
    import Census_Store
    import Census_Test_Support
    import Git
    import GitHub_API
    import JSON
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    extension `Census.Site Tests`.Private {
        @Test(.timeLimit(.minutes(1))) func `the readiness of a public package names no private one, beneath it, in a reason or in an exception`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            func facts(_ name: GitHub.API.Repository.Name, taking: [Swift.String]) -> Census.Revision.Facts {
                var facts = Census.Revision.Facts.invented(
                    organization: "stack",
                    name: name,
                    dependencies: taking.map { .init($0)! },
                    products: [.init(name.underlying)],
                    targets: [.init(name.underlying)],
                    types: ["Plain"]
                )
                facts.source = .init(content: name.underlying, named: taking)
                return facts
            }
            _ = try await store.ingest(
                .init(
                    name: "private beneath",
                    at: .init(secondsSinceUnixEpoch: 1_000),
                    revisions: [
                        facts("open-plain", taking: ["stack/under-ash", "stack/shown-oak"]),
                        facts("under-ash", taking: ["stack/open-plain"]),
                        facts("shown-oak", taking: []),
                    ]
                )
            )
            func placement(_ repository: Census.Repository.ID, _ visibility: GitHub.API.Repository.Visibility, excepting: Census.Exception.Issue? = nil) -> Census.Placement {
                .init(
                    repository: .init(repository.underlying)!,
                    visibility: visibility,
                    archived: false,
                    statement: .init(class: .atom, exceptions: excepting.map { [.init(kind: .linux, issue: $0, who: "owner")] } ?? [])
                )
            }
            _ = try await store.place(
                .init(
                    owners: ["stack"],
                    placements: [
                        placement("stack/open-plain", .public, excepting: .init("stack/under-ash#3")),
                        placement("stack/shown-oak", .public),
                        placement("stack/under-ash", .private),
                    ],
                    at: .init(secondsSinceUnixEpoch: 1_000),
                    complete: true
                )
            )
            _ = try await store.derive()
            _ = try await store.standings(at: .init(secondsSinceUnixEpoch: 2_000))
            let stored = try await store.standing(of: ["stack/open-plain"])
            #expect(stored.first?.beneath == ["stack/shown-oak", "stack/under-ash"])
            #expect(stored.first?.failed.contains { $0.text.contains("under-ash") } == true)
            let pages = try await `Census.Site Tests`.pages(database)
            let ready = try await pages.ready(repository: nil)
            #expect(ready.map(\.repository) == ["stack/open-plain", "stack/shown-oak"])
            let open = try #require(ready.first)
            #expect(open.state == .notReady)
            #expect(open.beneath == ["stack/shown-oak"])
            #expect(open.exceptions.isEmpty)
            #expect(open.reasons.contains { $0.kind == .beneath })
            #expect(open.reasons.contains { $0.text == "a private repository is named in it" })
            let one = try await pages.ready(repository: "stack/open-plain")
            for answer in [ready.json.serialize(), one.json.serialize()] {
                #expect(!answer.contains("under-ash"))
            }
            await #expect(throws: Census.Absence.notFound) { try await pages.ready(repository: "stack/under-ash") }
        }
    }
#endif
