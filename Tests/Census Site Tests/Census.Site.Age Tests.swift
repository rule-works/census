#if Site && MCP && ISO_9075
    import Byte
    import Census
    import Census_MCP
    import Census_Pages
    import Census_Site
    import Census_Store
    import Census_Test_Support
    import Git
    import IETF_RFC_9110
    import JSON
    import Model_Context_Protocol_Server
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    extension `Census.Site Tests` {
        @Suite(.timeLimit(.minutes(1))) struct Age {
            static let head = "00000000000000000000000000000000000000a1"

            static func pages(hiding hidden: Set<Census.Repository.ID> = []) async throws -> Census.Pages {
                let database = try SQLite.Database()
                let store = Census.Store(database)
                try await store.install()
                _ = try await store.ingest(.unsound)
                let head = try #require(Git.Object.ID(rawValue: Self.head))
                _ = try await store.record(
                    Census.Interface(
                        repository: "stack/alpha",
                        head: head,
                        platform: "linux",
                        run: "https://invented.example/runs/1",
                        at: .init(secondsSinceUnixEpoch: 3_600),
                        symbols: [.init(module: "Alpha", kind: "struct", name: "Alpha.Invented", declaration: "public struct Invented")]
                    )
                )
                return try await `Census.Site Tests`.pages(database, hiding: hidden)
            }

            static func texts(_ name: String, _ arguments: [(String, JSON)], of pages: Census.Pages) async throws -> [String] {
                let server = Census.MCP.server(pages, version: "invented")
                let tool = try #require(server.tools.first { $0.definition.name == name })
                return await tool.call(.object(arguments)).content.compactMap { content in
                    guard case .text(let text) = content else { return nil }
                    return text.text
                }
            }

            @Test func `a signed-in answer says which run it comes from and how old one repository's interface is`() async throws {
                let pages = try await Self.pages()
                let run = try #require(try await pages.runs().last)
                let texts = try await Self.texts("census_runs", [], of: pages)
                #expect(texts.count == 2)
                let whole = try JSON.parse(try #require(texts.last))
                #expect(Swift.Int(whole["as-of"]["run"]["id"]) == run.id.underlying)
                #expect((whole["as-of"]["facts"].array ?? []).isEmpty)
                let one = try JSON.parse(try #require(try await Self.texts("census_symbols", [("repository", "stack/alpha")], of: pages).last))
                let fact = try #require(one["as-of"]["facts"].array?.first { Swift.String($0["source"]) == "interface" })
                #expect(Swift.String(fact["head"]) == Self.head)
            }

            @Test func `each declaration found gives the commit of the interface that holds it`() async throws {
                let pages = try await Self.pages()
                let match = try #require(try await pages.declarations(words: "invented", limit: nil).matches.first)
                #expect(match.head?.rawValue == Self.head)
                #expect(match.at == Time.Instant(secondsSinceUnixEpoch: 3_600))
            }

            @Test func `a public copy and a page say how old they are, and nothing of a hidden repository`() async throws {
                let pages = try await Self.pages()
                let site = Census.Site(pages: pages)
                let copy = await `Census.Site Tests`.get("/packages/stack/alpha/interface.json", from: site)
                let stated = try #require(copy?.headers[.init(unchecked: "Census-As-Of")].first?.text)
                #expect(stated.contains(Self.head))
                let page = `Census.Site Tests`.text(await `Census.Site Tests`.get("/packages/stack/alpha/interface", from: site))
                #expect(page.contains("interface at commit 000000000000, 1970-01-01 01:00 UTC."))
                let closed = try await Self.pages(hiding: ["stack/alpha"])
                let age = try #require(await closed.age(.init(repository: "stack/alpha")))
                #expect(age.facts.isEmpty)
            }
        }
    }
#endif
