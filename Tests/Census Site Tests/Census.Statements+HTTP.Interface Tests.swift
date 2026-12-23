#if Site && MCP && ISO_9075 && Refresh
    import Census
    import Census_Refresh
    import Census_Routing
    import Census_Store
    import GitHub_API
    import HTTP
    import HTTP_Router
    import HTTP_Router_Interface
    import JSON
    import SQLite
    import SQLite_SQL
    import Testing
    import Time

    @Suite struct `Census.Statements+HTTP.Interface Tests` {
        static func statements() async throws -> (direct: Census.Statements, sent: Census.Statements) {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let direct = Census.Statements(database, now: { .init(secondsSinceUnixEpoch: 2_000) }, say: { _ in })
            let sent = Census.Statements(sending: { request throws(HTTP.Router.Error) in
                guard let response = try await Census.Statements.response(to: request, with: direct) else { throw .mismatch }
                return response
            })
            return (direct, sent)
        }

        @Test func `a statement sent as a request answers as the call does, a refusal too`() async throws {
            let (_, sent) = try await Self.statements()
            var row = Census.Statements.Repository(of: .init("invented/open")!)
            row.role = .set(.written("contracts"))
            let unplaced = Census.Statements.Refusal("\(Census.Repository.Statement.Refusal(unplaced: ["invented/open"]))")
            await #expect(throws: unplaced) { try await sent.state(repositories: [row]) }
            row.visibility = .public
            row.archived = false
            #expect(try await sent.state(repositories: [row]) == .init(stated: 1))
        }

        @Test func `a verdict sent as a request answers as the call does, a refusal too`() async throws {
            let (direct, sent) = try await Self.statements()
            let stated = try Census.Statements.Verdict(jsonString: #"{"report":"thinning","repository":"invented/open","verdict":"splits","reason":"It is thin."}"#)
            #expect(try await sent.judge(verdicts: [stated]) == direct.judge(verdicts: [stated]))
            await #expect(throws: Census.Statements.Refusal("verdicts names none")) { try await sent.judge(verdicts: []) }
        }
    }
#endif
