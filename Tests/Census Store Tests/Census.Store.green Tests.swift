#if Store && Rules
    import Census
    import Census_Store
    import Census_Test_Support
    import Git
    import GitHub_API
    import SQLite
    import SQLite_SQL
    import Tagged
    import Testing
    import Time

    @Suite struct `Census.Store.green Tests` {
        static func placed(_ visibility: GitHub.API.Repository.Visibility) throws -> Census.Placement.Listing {
            .init(
                owners: ["rule-codes"],
                placements: [
                    .init(repository: try #require(.init("rule-codes/invented")), visibility: visibility, archived: false, statement: .init(class: .product))
                ],
                at: Time.Instant(secondsSinceUnixEpoch: 1000),
                complete: true
            )
        }

        @Test func `green holds the head of the newest Linux sweep that did not find it red`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            _ = try await store.place(Self.placed(.public))
            let head = Git.Object.ID.invented(1)
            _ = try await store.record(.invented(.linux, at: 1_000, checks: [("rule-codes/invented", head, .green)]))
            _ = try await store.record(.invented(.linux, at: 2_000, checks: [("rule-codes/invented", .invented(2), .red)]))
            _ = try await store.record(.invented(.macos, at: 3_000, checks: [("rule-codes/invented", .invented(3), .green)]))
            #expect(await store.green() == ["rule-codes/invented": "\(head)"])
        }

        @Test func `green names no repository that is private or that census does not place`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            _ = try await store.record(.invented(.linux, at: 1_000, checks: [("rule-codes/invented", .invented(1), .green)]))
            #expect(await store.green().isEmpty)
            _ = try await store.place(Self.placed(.private))
            #expect(await store.green().isEmpty)
        }
    }
#endif
