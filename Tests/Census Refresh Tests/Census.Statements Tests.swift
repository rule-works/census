#if Refresh
    import Census
    import Census_Refresh
    import Census_Store
    import GitHub_API
    import ISO_9075_Call_Level_Interface
    import JSON
    import SQLite
    import SQLite_SQL
    import Synchronization
    import Testing
    import Time

    @Suite(.timeLimit(.minutes(1))) struct `Census.Statements Tests` {
        static func database() async throws -> SQLite.Database {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            _ = try await Census.Store(database).place(
                .init(
                    owners: ["invented"],
                    placements: [.init(repository: .init("invented/open")!, visibility: .public, archived: false, statement: .init(class: .product))],
                    at: .init(secondsSinceUnixEpoch: 1_000),
                    complete: true
                )
            )
            return database
        }

        static func statements(_ database: SQLite.Database) -> Census.Statements {
            .init(database, now: { .init(secondsSinceUnixEpoch: 2_000) }, say: { _ in })
        }

        @Test func `a write that fails is said with its text, and only a lost connection is answered as passing`() {
            // SAFETY: `say` is a synchronous closure that may run on any thread, so no actor can stand in.
            let said = Mutex<[Swift.String]>([])
            @Sendable func say(_ line: Swift.String) { said.withLock { $0.append(line) } }
            let refused = ISO.`9075`.Error.execution("function substr(text, bigint) does not exist")
            let failed = Census.Statements.Refusal(refused, writing: "census's inventory", in: "census_state", say: say)
            #expect(failed == .init(kind: .failed, reason: "census's inventory could not be written: \(refused)"))
            let passing = Census.Statements.Refusal(.connection("closed"), writing: "census's verdicts", in: "census_verdict", say: say)
            #expect(passing == .init(kind: .passing, reason: "census's verdicts could not be written just now; try again"))
            #expect(
                said.withLock { $0 } == [
                    "census_state: census could not be written: \(refused)",
                    "census_verdict: census could not be written: \(ISO.`9075`.Error.connection("closed"))",
                ]
            )
        }

        @Test func `a statement is kept in the inventory`() async throws {
            let database = try await Self.database()
            var row = Census.Statements.Repository(of: .init("invented/open")!)
            row.class = .set(.written(.standard))
            #expect(try await Self.statements(database).state(repositories: [row]) == .init(stated: 1))
            #expect(try await Census.Store(database).placements().map(\.statement) == [.init(class: .standard)])
        }

        @Test func `a stated atom or composition is refused by name`() async throws {
            let database = try await Self.database()
            for word in Census.Repository.Class.computed {
                var row = Census.Statements.Repository(of: .init("invented/open")!)
                row.class = .set(.written(word))
                await #expect(throws: Census.Statements.Refusal("\(Census.Repository.Statement.Refusal(computed: ["invented/open"]))")) {
                    try await Self.statements(database).state(repositories: [row])
                }
            }
        }

        @Test func `a call that states nothing is refused`() async throws {
            let statements = Self.statements(try await Self.database())
            await #expect(throws: Census.Statements.Refusal("repositories names none")) { try await statements.state(repositories: []) }
            await #expect(throws: Census.Statements.Refusal("verdicts names none")) { try await statements.judge(verdicts: []) }
        }
    }
#endif
