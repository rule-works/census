#if os(Linux) && !DEBUG
    import Byte
    import Cardinal
    import Census
    import Census_API
    import Census_MCP
    import Census_Pages
    import Census_Routing
    import Census_Site
    import Census_Store
    import Census_Test_Support
    import Environment
    import File_System
    import IETF_RFC_9110
    import ISO_9075_Call_Level_Interface
    import JSON
    import Linux_Kernel
    import Linux_Kernel_Memory_Standard
    import Model_Context_Protocol_Server
    import PostgreSQL
    import PostgreSQL_Fill
    import PostgreSQL_SQL
    import PostgreSQL_Test_Support
    import Testing

    @Suite(
        .enabled(
            if: postgreSQL && Environment.read("CENSUS_GROWTH") != nil,
            "set POSTGRES_HOST and CENSUS_GROWTH, and run in release, to measure the requests"
        ),
        .postgreSQL(configuration: .test, setUp: []),
        .serialized,
        .timeLimit(.minutes(60))
    )
    struct `Request Growth Tests` {
        @Test func `every request is measured at two sizes of the store`() async throws {
            let path = try #require(Environment.read("CENSUS_GROWTH"))
            let database = PostgreSQL.Test.Database.database
            try await Census.Store(database).install()

            let small = try await Self.measure(database, size: Self.size)
            try await Self.empty(database)
            let large = try await Self.measure(database, size: Self.size * 2)

            var lines: [String] = []
            for (request, first) in small.sorted(by: { $0.key < $1.key }) {
                switch (first, large[request]) {
                case (.counted(let first), .counted(let second)):
                    lines.append(
                        Self.line([
                            ("target", .string(Self.target)), ("growth", .string(request)), ("size", .number(Self.size)),
                            ("small", .number(first.calls)), ("large", .number(second.calls)),
                            ("small bytes", .number(first.bytes)), ("large bytes", .number(second.bytes)),
                        ])
                    )

                case (.refused(let reason), _), (_, .some(.refused(let reason))):
                    lines.append(Self.unmeasured(request, reason))

                case (_, nil):
                    lines.append(Self.unmeasured(request, "not made with the larger store"))
                }
            }
            for name in `Recordings Tests`.writing.map(\.tool) {
                lines.append(Self.unmeasured("tool census_\(name)", "it changes the store, and no arguments for a filled store are stated"))
            }
            try File(File.Path(path)).write.atomic(lines.joined(separator: "\n") + "\n")
        }
    }

    extension `Request Growth Tests` {
        static let target = "Census Server"
        static let size = 1024

        enum Outcome {
            case counted((calls: Int, bytes: Int))
            case refused(String)
        }

        static func line(_ fields: [(String, JSON)]) -> String { JSON.object(fields).serialize() }

        static func unmeasured(_ request: String, _ reason: String) -> String {
            Self.line([("target", .string(Self.target)), ("unmeasured", .string(request)), ("reason", .string(reason))])
        }

        static func tables(_ database: PostgreSQL.Database, holding column: String?) async throws -> [String] {
            let condition = column.map { " AND column_name = '\($0)'" } ?? ""
            let names = try await database.read { connection throws(ISO.`9075`.Error) in
                try connection.fetchAll(
                    """
                    SELECT DISTINCT CAST(table_name AS TEXT) FROM information_schema.columns
                    WHERE table_schema = current_schema()\(raw: condition)
                    """
                ) { row throws(ISO.`9075`.Error) in try row.value(at: 0) }
            }
            return names.compactMap { if case .text(let name) = $0 { name } else { nil } }
                .filter { !$0.lowercased().contains("migration") }
                .sorted()
        }

        static func empty(_ database: PostgreSQL.Database) async throws {
            let tables = try await Self.tables(database, holding: nil)
            let list = tables.map { "\"\($0)\"" }.joined(separator: ", ")
            try await database.write { (connection: borrowing PostgreSQL.Connection) throws(ISO.`9075`.Error) in
                _ = try connection.execute("TRUNCATE \(raw: list) RESTART IDENTITY CASCADE")
            }
        }

        static func measure(_ database: PostgreSQL.Database, size: Int) async throws -> [String: Outcome] {
            var pins: [PostgreSQL.Fill.Pin] = []
            for (column, value) in [("repository", "stack/pair"), ("head", String(repeating: "f5", count: 20))] {
                pins += try await Self.tables(database, holding: column).map { .init(table: $0, column: column, value: value) }
            }
            pins.append(.init(table: "runs", column: "id", value: "1000000"))
            let report = try await PostgreSQL.Fill(size: Cardinal(UInt(size)), pins: pins).run(on: database)
            for gap in report.gaps { print("fill \(size): \(gap)") }

            var outcomes: [String: Outcome] = [:]
            let pages = Census.Pages(database, showing: `Recordings Tests`.everyone, measuring: { .init(bytes: 4_096, bound: 8_192, tables: [.init(name: "mentions", bytes: 2_048, rows: 8, dead: 1)]) }, now: { Census.Laws.Instance.now })
            let server = Census.MCP.server(pages, version: "0")
            for (name, arguments) in Self.tools {
                let request = "tool census_\(name) \(arguments)"
                let line = #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"census_\#(name)","arguments":\#(arguments)}}"#
                outcomes[request] = await Self.counted(request, size: size) {
                    let answer = await server.respond(to: line) ?? ""
                    return (answer.utf8.count, Self.refusal(of: answer))
                }
            }
            let site = Census.Site(pages: Census.Pages(database, measuring: { .init(bytes: 4_096, bound: 8_192, tables: [.init(name: "mentions", bytes: 2_048, rows: 8, dead: 1)]) }, now: { Census.Laws.Instance.now }))
            for address in Self.addresses {
                let request = "GET \(address)"
                outcomes[request] = await Self.counted(request, size: size) {
                    let asked = IETF.RFC.`9110`.Message.Request<[Byte]>(method: .get, target: .init(unchecked: address))
                    guard let answer = await site.answer(asked) else { return (0, "there is no page") }
                    let code = answer.status.code
                    return (answer.content?.count ?? 0, code == 200 ? nil : "it answers with status \(code)")
                }
            }
            return outcomes
        }

        static func refusal(of answer: String) -> String? {
            let response: JSON
            do throws(JSON.Error) {
                response = try JSON.parse(answer)
            } catch {
                return "it gives no JSON answer"
            }
            guard Bool(response["result"]["isError"]) == true || response["result"] == .null else { return nil }
            let said = String(response["result"]["structuredContent"]["error"])
            return said.isEmpty ? "it answers with an error" : "it answers with the error: \(said)"
        }

        static func counted(_ request: String, size: Int, _ make: () async -> (bytes: Int, refusal: String?)) async -> Outcome {
            _ = await make()
            let before = Linux.Memory.Allocation.Count.capture()
            let answer = await make()
            let after = Linux.Memory.Allocation.Count.capture()
            print("request \(size): \(request): answer of \(answer.bytes) bytes")
            if let refusal = answer.refusal { return .refused(refusal) }
            return .counted(
                (
                    calls: Int(clamping: after.calls.rawValue - before.calls.rawValue),
                    bytes: Int(clamping: after.bytes.rawValue - before.bytes.rawValue)
                )
            )
        }

        static var tools: [(name: String, arguments: String)] {
            `Recordings Tests`.reading.flatMap { tool, arguments in
                let pinned = arguments.map { $0.replacing("stack/couple", with: "stack/pair") }
                let wanted = pinned.filter { $0 == "{}" || $0 == `Recordings Tests`.one }
                var seen: Set<String> = []
                return (wanted.isEmpty ? Array(pinned.prefix(1)) : wanted).filter { seen.insert($0).inserted }.map { (tool, $0) }
            }
        }

        static var addresses: [String] {
            var addresses: [String] = []
            var page: Census.Pages.Page? = .worklist(nil)
            while let current = page {
                addresses += [current.address, current.copy]
                page = `Recordings Tests`.recorded(current).next
            }
            var seen: Set<String> = []
            return
                addresses
                .map { $0.replacing("stack%2Fcouple", with: "stack%2Fpair").replacing("stack/couple", with: "stack/pair") }
                .filter { seen.insert($0).inserted }
        }
    }
#endif
