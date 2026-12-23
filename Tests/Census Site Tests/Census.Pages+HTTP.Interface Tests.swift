#if Site && ISO_9075
    import Census
    import Census_Pages
    import Census_Routing
    import Census_Store
    import GitHub_API
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    extension `Census.Site Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Client {
            @Test func `a client sent through the pages' own answer gives what the pages give`() async throws {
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
                let pages = Census.Pages(database)
                let client = Census.Pages { (request: HTTP.Router.Request) async throws(HTTP.Router.Error) -> HTTP.Router.Response in
                    guard let response = try await Census.Pages.response(to: request, with: pages) else { throw .mismatch }
                    return response
                }
                let placed = try await client.placement(owner: nil, repository: nil)
                #expect(placed.map(\.repository.description) == ["stack/alpha"])
                #expect(placed == (try await pages.placement(owner: nil, repository: nil)))
                await #expect(throws: Census.Absence.notFound) {
                    _ = try await client.placement(owner: nil, repository: "stack/absent")
                }
            }
        }
    }
#endif
