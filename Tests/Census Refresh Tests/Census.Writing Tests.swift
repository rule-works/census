#if Refresh
    import Census
    import Census_Refresh
    import Census_Store
    import GitHub
    import ISO_9075_Call_Level_Interface
    import SQLite
    import SQLite_SQL
    import Synchronization
    import Testing
    import Time

    @Suite(.timeLimit(.minutes(1))) struct `Census.Writing Tests` {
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

        static func writing(_ database: SQLite.Database) -> Census.Writing {
            .init(database, now: { .init(secondsSinceUnixEpoch: 2_000) }, say: { _ in })
        }

        @Test func `a write that fails is said with its text, and only a lost connection is answered as passing`() {
            // SAFETY: `say` is a synchronous closure that may run on any thread, so no actor can stand in.
            let said = Mutex<[Swift.String]>([])
            @Sendable func say(_ line: Swift.String) { said.withLock { $0.append(line) } }
            let refused = ISO.`9075`.Error.execution("function substr(text, bigint) does not exist")
            #expect(Census.Writing.Fault(refused, in: "census_state", say: say) == .failed("\(refused)"))
            #expect(Census.Writing.Fault(.connection("closed"), in: "census_verdict", say: say) == .passing)
            #expect(
                said.withLock { $0 } == [
                    "census_state: census could not be written: \(refused)",
                    "census_verdict: census could not be written: \(ISO.`9075`.Error.connection("closed"))",
                ]
            )
        }

        @Test func `a statement is kept in the inventory`() async throws {
            let database = try await Self.database()
            let stated = try await Self.writing(database).state([(.init("invented/open")!, .init(.init(class: .atom), naming: [.class]))], [], [])
            #expect(try stated.get() == 1)
        }
    }
#endif
