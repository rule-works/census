import Byte
import Census
import Census_API
import Census_MCP
import Census_Pages
import Census_Routing
import Census_Site
import Census_Store
import Census_Test_Support
import Command
import Environment
import File_System
import File_System_Test_Support
import GitHub
import IETF_RFC_9110
import ISO_9075_Call_Level_Interface
import JSON
import Model_Context_Protocol_Server
import PostgreSQL
import PostgreSQL_SQL
import PostgreSQL_Test_Support
import Process
import SQL
import SQL_Migrations
import SQLite
import SQLite_SQL
import Test
import Testing
import Time

@testable import Census_Server

@Suite(.timeLimit(.minutes(5))) struct `Recordings Tests` {
    typealias Instance = Census.Laws.Instance

    static let everyone: Set<GitHub.Repository.Visibility> = [.public, .private, .internal]

    static func filled<Database: ISO.`9075`.Database>(_ database: Database) async throws -> Database {
        try await Census.Store(database).install()
        try await Instance.fill(database)
        return database
    }

    @Test func `hold what every tool answers on SQLite`() async throws {
        try Self.hold(try await Self.answers(on: try await Self.filled(try SQLite.Database())), in: "Tools")
    }

    @Test func `hold what every page shows on SQLite`() async throws {
        try Self.hold(try await Self.shown(on: try await Self.filled(try SQLite.Database())), in: "Pages")
    }

    @Test func `hold what every reading command prints on SQLite`() async throws {
        try await File.Directory.temporary { scratch in
            let file = "\(scratch.path.string)/census.sqlite"
            try await Self.filled(try SQLite.Database(path: File.Path(file))).close()
            try Self.hold(try Self.printed(over: file), in: "Commands")
        }
    }

    @Test func `the public surface names no private repository`() async throws {
        let database = try await Self.filled(try SQLite.Database())
        let name = "hidden-ledger"
        for (page, text) in try await Self.shown(on: database) where page != "refused.txt" {
            #expect(!text.lowercased().contains(name), "\(page)")
        }
        let tools = Census.MCP.tools(Census.Pages(database, now: { Instance.now }))
        for tool in tools {
            for (called, arguments) in Self.reading where tool.definition.name == "census_\(called)" {
                for argument in arguments where !argument.contains(name) {
                    let result = String(describing: await tool.call(try JSON.parse(argument)))
                    #expect(!result.lowercased().contains(name), "\(called) \(argument)")
                }
            }
        }
    }
}

@Suite(
    .enabled(if: postgreSQL, "POSTGRES_HOST is not set: no PostgreSQL server to ask"),
    .postgreSQL(configuration: .test, setUp: []),
    .timeLimit(.minutes(5))
)
struct `Recordings on PostgreSQL` {
    @Test func `hold what every tool answers`() async throws {
        let database = try await `Recordings Tests`.filled(PostgreSQL.Test.Database.database)
        try `Recordings Tests`.hold(try await `Recordings Tests`.answers(on: database), in: "Tools")
    }

    @Test func `hold what every page shows and every reading command prints`() async throws {
        let database = try await `Recordings Tests`.filled(PostgreSQL.Test.Database.database)
        try `Recordings Tests`.hold(try await `Recordings Tests`.shown(on: database), in: "Pages")
        let names = try await database.read { connection throws(ISO.`9075`.Error) in
            try connection.fetchAll("SELECT current_database()") { row throws(ISO.`9075`.Error) in try row.value(at: 0) }
        }
        guard case .text(let name)? = names.first else {
            Issue.record("the server names no database")
            return
        }
        let user = Environment.read("POSTGRES_USER") ?? Environment.read("USER") ?? "postgres"
        let place = "\(Environment.read("POSTGRES_HOST") ?? "localhost"):\(Environment.read("POSTGRES_PORT") ?? "5432")"
        try `Recordings Tests`.hold(try `Recordings Tests`.printed(over: "postgres://\(user)@\(place)/\(name)"), in: "Commands")
    }
}

extension `Recordings Tests` {
    static func hold(_ answers: [String: String], in name: String) throws {
        let root = String(#filePath).split(separator: "/", omittingEmptySubsequences: false).dropLast().joined(separator: "/")
        let directory = try File.Directory(validating: "\(root)/Recordings/\(name)/__Snapshots__")
        try directory.create.recursive()
        var texts: [String: String] = [:]
        for file in try directory.files() {
            let path = file.path.string
            let bytes = try File(file.path).read.bytes()
            texts[path.split(separator: "/").last.map(String.init) ?? path] = String(decoding: bytes.map(\.bitPattern), as: UTF8.self)
        }
        let recording = Environment.read("SWIFT_SNAPSHOT_RECORD").flatMap(Test::Test.Snapshot.Recording.init(rawValue:)) ?? .never
        let found = Test::Test.Snapshot.Recordings(texts).compare(answers, recording: recording)
        for failure in found.failures { Issue.record("\(name)/\(failure)") }
        for file in texts.keys where found.kept.texts[file] == nil { try File(File.Path("\(directory.path.string)/\(file)")).delete() }
        for (file, text) in found.kept.texts where texts[file] != text { try File(File.Path("\(directory.path.string)/\(file)")).write.atomic(text) }
    }
}

extension `Recordings Tests` {
    static func answers<Database: ISO.`9075`.Database>(on database: Database) async throws -> [String: String] {
        let pages = Census.Pages(database, showing: Self.everyone, measuring: { 4_096 }, now: { Instance.now })
        let plain = Census.MCP.server(pages, version: "0")
        let store = Census.Store(database)
        let writing = Census.Writing(
            state: { changes, placing, renames throws(Census.Writing.Fault) in
                do throws(ISO.`9075`.Error) {
                    return try await store.state(changes, placing: placing, renaming: renames, at: Instance.now).map { Int(clamping: $0) }
                } catch {
                    throw .failed("\(error)")
                }
            },
            judge: { verdicts throws(Census.Writing.Fault) in
                do throws(ISO.`9075`.Error) {
                    return Int(clamping: try await store.judge(verdicts, at: Instance.now))
                } catch {
                    throw .failed("\(error)")
                }
            }
        )
        let server = ModelContextProtocol.Server(name: "census", version: "0", instructions: plain.instructions, tools: Census.MCP.tools(pages, writing: writing))
        func ask(_ method: String, _ parameters: String) async throws -> JSON {
            let line = #"{"jsonrpc":"2.0","id":1,"method":"\#(method)","params":\#(parameters)}"#
            return try JSON.parse(try #require(await server.respond(to: line)))
        }
        func call(_ tool: String, _ arguments: String) async throws -> (text: String, refused: Bool) {
            let result = try await ask("tools/call", #"{"name":"census_\#(tool)","arguments":\#(arguments)}"#)["result"]
            let refused = Bool(result["isError"]) == true
            var parts = ["\(arguments)\n\(refused ? "refused" : "answered")"]
            for content in try #require(result["content"].array) {
                let text = String(content["text"])
                parts.append(Self.indented(text) ?? text)
            }
            return (parts.joined(separator: "\n") + "\n", refused)
        }
        var texts = [
            "contract.txt": """
            \(try await ask("initialize", #"{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"test","version":"0"}}"#).serialize(layout: .indented))
            \(try await ask("tools/list", "{}").serialize(layout: .indented))

            """
        ]
        for (tool, arguments) in Self.reading {
            var parts: [String] = []
            for argument in arguments { parts.append(try await call(tool, argument).text) }
            texts["\(tool).txt"] = parts.joined(separator: "\n")
        }
        for (tool, calls) in Self.writing {
            var parts: [String] = []
            var refusals = 0
            for (called, arguments) in calls {
                let (text, refused) = try await call(called, arguments)
                parts.append(text)
                if refused { refusals += 1 }
            }
            #expect(refusals > 0 && refusals < calls.count, "\(tool) refuses \(refusals) of \(calls.count) calls")
            texts["\(tool).txt"] = parts.joined(separator: "\n")
        }
        let called = Set(Self.reading.map(\.tool) + Self.writing.map(\.tool))
        for tool in server.tools { #expect(called.contains(String(tool.definition.name.dropFirst("census_".count))), "\(tool.definition.name) has no recorded call") }
        return texts
    }

    static func indented(_ text: String) -> String? {
        guard text.hasPrefix("{") || text.hasPrefix("[") else { return nil }
        do throws(JSON.Error) {
            return try JSON.parse(text).serialize(layout: .indented)
        } catch {
            return nil
        }
    }
}

extension `Recordings Tests` {
    static func shown<Database: ISO.`9075`.Database>(on database: Database) async throws -> [String: String] {
        let site = Census.Site(pages: Census.Pages(database, measuring: { 4_096 }, now: { Instance.now }))
        func shown(_ address: String) async -> String {
            let request = IETF.RFC.`9110`.Message.Request<[Byte]>(method: .get, target: .init(unchecked: address))
            guard let answer = await site.answer(request) else { return "\(address)\nno page\n" }
            let headers = answer.headers.map { "\($0.name.rawValue): \($0.value.rawValue)" }.joined(separator: "\n")
            let text = String(decoding: (answer.content ?? []).map(\.bitPattern), as: UTF8.self)
            let body = Self.indented(text) ?? Self.lines(ofPage: text)
            return "\(address)\n\(answer.status.code)\n\(headers)\n\n\(body)\n"
        }
        var texts: [String: String] = [:]
        var page: Census.Pages.Page? = .worklist(nil)
        while let current = page {
            let (name, next) = Self.recorded(current)
            texts["\(name).html.txt"] = await shown(current.address)
            texts["\(name).json.txt"] = await shown(current.copy)
            page = next
        }
        texts["sites.json.txt"] = await shown("/repositories/sites.json?repository=stack%2Fcouple")
        texts["tests.json.txt"] = await shown("/packages/acme/orchard/tests.json")
        var refused: [String] = []
        for address in Self.refused { refused.append(await shown(address)) }
        texts["refused.txt"] = refused.joined(separator: "\n")
        return texts
    }

    static func lines(ofPage text: String) -> String {
        var rest = text[...]
        for tag in ["style", "script"] {
            var kept = ""
            while let open = rest.firstRange(of: "<\(tag)"), let close = rest[open.upperBound...].firstRange(of: "</\(tag)>") {
                kept += rest[..<open.lowerBound]
                rest = rest[close.upperBound...]
            }
            rest = (kept + rest)[...]
        }
        return String(rest).replacing("><", with: ">\n<")
    }
}

extension `Recordings Tests` {
    static func printed(over database: String) throws -> [String: String] {
        let root = String(#filePath).split(separator: "/", omittingEmptySubsequences: false).dropLast(3).joined(separator: "/")
        let beside = CommandLine.arguments.first.map { $0.split(separator: "/", omittingEmptySubsequences: false).dropLast().joined(separator: "/") }
        let places = [beside, "\(root)/.build/debug"].compactMap(\.self).map { "\($0)/census" }
        let executable = try #require(places.first { place in (try? File(File.Path(place)).stat.exists) == true }, "no census command in \(places)")
        let kept = ["PATH", "HOME", "LD_LIBRARY_PATH", "POSTGRES_PASSWORD", "POSTGRES_SSLMODE", "POSTGRES_SSLROOTCERT"]
        let environment = Dictionary(uniqueKeysWithValues: kept.compactMap { name in Environment.read(name).map { (name, $0) } })
        func run(_ arguments: [String]) throws -> String {
            let given = arguments.map { $0 == "DATABASE" ? database : $0 }
            let output = try Process.Spawn.run(.init(executable: executable, arguments: given, environment: environment, stdout: .pipe, stderr: .pipe))
            func text(_ bytes: [UInt8]?) -> String { String(decoding: bytes ?? [], as: UTF8.self).replacing(database, with: "DATABASE") }
            return "census \(arguments.joined(separator: " "))\n\(output.status)\n--- standard output\n\(text(output.stdout))--- standard error\n\(text(output.stderr))"
        }
        var texts = ["census.txt": try run(["--help"])]
        var command: Census.Server.CLI? = .findings(.init())
        while let current = command {
            let (name, calls, next) = Self.recorded(current)
            var parts = [try run([name, "--help"])]
            for call in calls { parts.append(try run([name] + call)) }
            texts["\(name).txt"] = parts.joined(separator: "\n")
            command = next
        }
        return texts
    }
}
