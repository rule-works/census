#if Site && MCP && ISO_9075
    import Census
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
    import Path
    import SQLite
    import SQLite_SQL
    import Testing
    import Text
    import Time

    extension `Census.Site Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Mentions {
            @Test func `the tool and the page give the files that write a name, and refuse a module no target declares`() async throws {
                let database = try SQLite.Database()
                let store = Census.Store(database)
                try await store.install()
                var alpha = Census.Revision.Facts.invented(organization: "stack", name: "alpha", class: .atom, products: ["Alpha"], targets: ["Alpha"], types: ["Alpha"])
                alpha.mentions = [
                    .init(package: alpha.packages[0].id, target: "Alpha", file: try Path(validating: "Sources/Alpha/Alpha.swift"), name: "run", lines: [2])
                ]
                _ = try await store.place(
                    .init(
                        owners: ["stack"],
                        placements: [.init(repository: .init("stack/alpha")!, visibility: .public, archived: false, statement: .init(class: .atom))],
                        at: .init(secondsSinceUnixEpoch: 1_000),
                        complete: true
                    )
                )
                _ = try await store.ingest(.init(name: "mentions", at: .init(secondsSinceUnixEpoch: 1_000), revisions: [alpha]))

                let pages = Census.Pages(database)
                let direct = try await pages.mentions(module: "Alpha", name: "run", limit: nil, after: nil)
                #expect(direct.uses.map(\.file) == ["Sources/Alpha/Alpha.swift"])
                #expect(direct.declaring == ["stack/alpha"])
                await #expect(throws: Census.Absence.notFound) {
                    try await pages.mentions(module: "Beta", name: "run", limit: nil, after: nil)
                }

                let asked: [(String, JSON)] = [("module", .string("Alpha")), ("name", .string("run"))]
                #expect(try await `Census.Site Tests`.tool("census_mentions", asked, of: pages) == direct.json.serialize())

                let site = Census.Site(pages: pages)
                let page = await `Census.Site Tests`.get("/repositories/mentions.json?module=Alpha&name=run", from: site)
                #expect(page?.status == .ok)
                #expect(try JSON.parse(`Census.Site Tests`.text(page)) == direct.json)
            }
        }
    }
#endif
