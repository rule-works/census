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
    import ISO_9075_3
    import JSON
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

            let growth = PostgreSQL.Fill.Growth(
                target: "Census Server",
                columns: [.init(name: "repository", value: "stack/pair"), .init(name: "head", value: String(repeating: "f5", count: 20))],
                pins: [
                    .init(table: "runs", column: "id", value: "1000000"),
                    .init(table: "interfaceShifts", column: "count", value: "1"),
                ]
            )
            let lines = try await growth.lines(
                on: database,
                unmeasured: `Recordings Tests`.writing.map(\.tool).map { name in
                    .init(name: "tool census_\(name)", reason: "it changes the store, and no arguments for a filled store are stated")
                }
            ) {
                Self.requests(database)
            }
            try File(File.Path(path)).write.atomic(lines)
        }
    }

    extension `Request Growth Tests` {
        static func requests(_ database: PostgreSQL.Database) -> [PostgreSQL.Fill.Growth.Request] {
            var requests: [PostgreSQL.Fill.Growth.Request] = []
            let tools = Self.tools
            let addresses = Self.addresses
            requests.reserveCapacity(tools.count + addresses.count)
            let pages = Census.Pages(
                database,
                showing: `Recordings Tests`.everyone,
                measuring: { .init(bytes: 4_096, bound: 8_192, tables: [.init(name: "mentions", bytes: 2_048, rows: 8, dead: 1)]) },
                now: { Census.Laws.Instance.now }
            )
            let server = Census.MCP.server(pages, version: "0")
            for (name, arguments) in tools {
                let line = #"{"jsonrpc":"2.0","id":1,"method":"tools/call","params":{"name":"census_\#(name)","arguments":\#(arguments)}}"#
                requests.append(
                    .init(name: "tool census_\(name) \(arguments)") {
                        let answer = await server.respond(to: line) ?? ""
                        return .init(bytes: Cardinal(UInt(answer.utf8.count)), refusal: Self.refusal(of: answer))
                    }
                )
            }
            let site = Census.Site(
                pages: Census.Pages(database, measuring: { .init(bytes: 4_096, bound: 8_192, tables: [.init(name: "mentions", bytes: 2_048, rows: 8, dead: 1)]) }, now: { Census.Laws.Instance.now })
            )
            for address in addresses {
                requests.append(
                    .init(name: "GET \(address)") {
                        let asked = IETF.RFC.`9110`.Message.Request<[Byte]>(method: .get, target: .init(unchecked: address))
                        guard let answer = await site.answer(asked) else { return .init(bytes: 0, refusal: "there is no page") }
                        let code = answer.status.code
                        return .init(bytes: Cardinal(UInt(answer.content?.count ?? 0)), refusal: code == 200 ? nil : "it answers with status \(code)")
                    }
                )
            }
            return requests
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
