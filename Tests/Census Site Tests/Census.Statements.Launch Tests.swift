#if MCP && Refresh
    import Census
    import Census_MCP
    import Census_Refresh
    import Census_Store
    import GitHub_API
    import JSON
    import Model_Context_Protocol_Server
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    @Suite struct `Census.Statements.Launch Tests` {
        static let product = GitHub.API.Repository.Slug(owner: "invented", name: "shop")
        static let library = GitHub.API.Repository.Slug(owner: "invented", name: "atom")

        static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            _ = try await Census.Store(database).place(
                .init(
                    owners: ["invented"],
                    placements: [
                        .init(repository: Self.product, visibility: .private, archived: false, statement: .init(class: .product)),
                        .init(repository: Self.library, visibility: .public, archived: false, statement: .init(class: .standard)),
                    ],
                    at: .init(secondsSinceUnixEpoch: 1_000),
                    complete: true
                )
            )
            return database
        }

        static func tools(_ database: SQLite.Database) -> [ModelContextProtocol.Server.Tool] {
            Census.MCP.tools(Census.Statements(database, now: { .init(secondsSinceUnixEpoch: 2_000) }, say: { _ in }))
        }

        static func call(_ name: String, _ arguments: [(String, JSON)], of database: SQLite.Database) async throws -> String {
            let tool = try #require(Self.tools(database).first { $0.definition.name == name })
            guard case .text(let text)? = await tool.call(.object(arguments)).content.first else {
                Issue.record("\(name) answered no text")
                return ""
            }
            return text.text
        }

        static func launched(_ repository: String, of database: SQLite.Database) async throws -> JSON {
            try JSON.parse(try await Self.call("census_launched", [("repository", .string(repository))], of: database))
        }

        @Test func `census_launched answers a product by name, with the instant of its first launch`() async throws {
            let database = try await Self.database()
            let store = Census.Store(database)
            #expect(Bool(try await Self.launched("invented/shop", of: database)["launched"]) == false)
            #expect(try await store.launch(Self.product, at: .init(secondsSinceUnixEpoch: 3_000)) == .init(secondsSinceUnixEpoch: 3_000))
            #expect(try await store.launch(Self.product, at: .init(secondsSinceUnixEpoch: 4_000)) == .init(secondsSinceUnixEpoch: 3_000))
            let answer = try await Self.launched("Invented/Shop", of: database)
            #expect(Bool(answer["launched"]) == true)
            #expect(Int(answer["at"]) == 3_000)
        }

        @Test func `a name census does not know, and one it does not state as a product, is not launched`() async throws {
            let database = try await Self.database()
            #expect(try await Census.Store(database).launch(Self.library, at: .init(secondsSinceUnixEpoch: 3_000)) == nil)
            for name in ["invented/atom", "invented/unknown", "elsewhere/shop"] {
                let answer = try await Self.launched(name, of: database)
                #expect(Bool(answer["launched"]) == false, "\(name)")
                #expect(answer["at"].isNull, "\(name)")
            }
        }

        @Test func `no tool a session calls records a launch`() async throws {
            let database = try await Self.database()
            #expect(Self.tools(database).map(\.definition.name) == ["census_state", "census_verdict", "census_launched"])
            let row: JSON = .object([("repository", "invented/shop"), ("launched", true), ("at", 3_000)])
            _ = try await Self.call("census_state", [("repositories", .array([row]))], of: database)
            #expect(Bool(try await Self.launched("invented/shop", of: database)["launched"]) == false)
        }
    }
#endif
