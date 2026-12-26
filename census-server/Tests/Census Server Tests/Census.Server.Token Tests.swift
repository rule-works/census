import Census
import Census_Inventory
import File_System
import File_System_Test_Support
import GitHub_API
import HTTP
import HTTP_Router
import HTTP_Router_Interface
import IETF_RFC_9110
import JSON
import Tagged
import Testing
import Time

@testable import Census_Server

@Suite(.timeLimit(.minutes(1))) struct `Census.Server.Token Tests` {
    /// `gh` signed in nowhere: it answers nothing.
    static func silent(_: [Swift.String], _: Swift.String) -> Swift.String? { nil }

    @Test func `the token of an owner is its own variable's, else GH_TOKEN, else what gh answers for that owner`() throws {
        let variables = ["MACOS_READ_RULE_WORKS": "works", "GH_TOKEN": "shared"]
        let own = try Census.Server.Token.read(for: "rule-works", environment: { variables[$0] }, gh: Self.silent)
        #expect(own.value == "works")
        #expect(own.own)
        let shared = try Census.Server.Token.read(for: "rule-codes", environment: { variables[$0] }, gh: Self.silent)
        #expect(shared.value == "shared")
        #expect(!shared.own)
        let asked = try Census.Server.Token.read(for: "rule-law", environment: { _ in nil }) { arguments, input in
            arguments == ["auth", "git-credential", "get"] && input.contains("path=rule-law/") ? "username=x\npassword=law\n" : nil
        }
        #expect(asked.value == "law")
        #expect(asked.own)
        let refused = try Census.Server.Token.read(for: "rule-law", environment: { _ in nil }) { arguments, _ in
            arguments == ["auth", "token"] ? "any\n" : nil
        }
        #expect(refused.value == "any")
        #expect(!refused.own)
        #expect(throws: Census.Server.Error.self) {
            try Census.Server.Token.read(for: "rule-law", environment: { _ in nil }, gh: Self.silent)
        }
    }

    /// GitHub as `token` reads it: each owner holds a public and a private repository, the private one listed only to
    /// the owner's own token.
    static func listing(_ request: HTTP.Router.Request, token: Swift.String) -> HTTP.Router.Response {
        guard
            let content = request.content,
            let asked = try? GitHub.API.Owner.Repositories.coder.parse(content.span)
        else { return `Census.Server Tests`.answer(.badRequest, .object([("message", .string("Bad"))])) }
        let first: Swift.UInt64 = asked.owner == "first" ? 1 : 3
        var entries: [GitHub.API.Owner.Repositories.Entry] = [
            .init(id: .init(first), name: "open", visibility: .public, archived: false, description: nil)
        ]
        if token == asked.owner.underlying {
            entries.append(.init(id: .init(first + 1), name: "closed", visibility: .private, archived: false, description: nil))
        }
        return `Census.Server Tests`.answer(.ok, page: .init(kind: .organization, total: .init(UInt(entries.count)), entries: entries, next: nil))
    }

    static func read(_ variables: [Swift.String: Swift.String], at seconds: Swift.Int64) async throws -> Census.Placement.Listing {
        try await Census.Server.Placement.listing(
            owners: ["first", "second"],
            at: .init(secondsSinceUnixEpoch: seconds),
            access: { owner throws(Census.Server.Error) in
                let token = try Census.Server.Token.read(for: owner, environment: { variables[$0] }, gh: Self.silent)
                let value = token.value
                return (GitHub.API(sending: { request in Self.listing(request, token: value) }), token.own)
            }
        )
    }

    static func held(_ placements: [Census.Placement]) -> [Swift.String] {
        placements.map(\.repository.description).sorted()
    }

    @Test func `two owners with a token each are read whole, and one without its own is named and keeps what it had`() async throws {
        try await File.Directory.temporary { scratch in
            let session = try await Census.Server.Session(try Census.Server.Database("\(scratch.path.string)/census.sqlite", password: nil))
            let both = try await Self.read(["MACOS_READ_FIRST": "first", "MACOS_READ_SECOND": "second"], at: 1)
            #expect(both.unread == [])
            _ = try await session.place(both)
            let all = ["first/closed", "first/open", "second/closed", "second/open"]
            #expect(Self.held(try await session.placements()) == all)

            let one = try await Self.read(["GH_TOKEN": "first"], at: 2)
            #expect(one.unread == ["second"])
            #expect(try Census.Placement.Listing(parsing: Array(JSON(one).serialize().utf8)).unread == ["second"])
            _ = try await session.place(one)
            #expect(Self.held(try await session.placements()) == all)
            await session.close()
        }
    }
}
