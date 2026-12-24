public import Census
import Census_Inventory
public import Command
import JSON
import Product_Macro
import Tagged

extension Census.Server.CLI {
    @Memberwise
    public struct Worklist: Swift.Sendable, Command::Command.`Protocol` {
        public var database: Swift.String = ""
        public var run: Swift.Int = 0
    }
}

extension Census.Server.CLI.Worklist {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "worklist",
            abstract: "Print what there is to do in a run: its findings and the sweeps' signals, package by package, each with its action.",
            discussion: """
                One line per item goes to standard output: rule or signal, package, action, and detail. An item is a \
                finding of a rule, or, without --run, a signal of the latest sweeps' results, with what is done about \
                it: lowest package first, then by rule, then by signal, then by detail, each by its bytes. Standard \
                error gets one line per rule that found something, then where the kind packages stand, then how many \
                items there are in how many packages. A run with nothing to do prints nothing and exits 0.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(
                \.database,
                name: .long(.literal("database")),
                placeholder: "url-or-file",
                help: .init(
                    abstract: "postgres://user@host:port/database, with the password in POSTGRES_PASSWORD, or the path of a SQLite file."
                ),
                environment: "CENSUS_DATABASE"
            )
            Command::Command.Option(
                \.run,
                name: .long(.literal("run")),
                placeholder: "number",
                help: .init(abstract: "The run asked; the latest unless given.")
            )
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard !database.isEmpty else { throw .validationFailed(reason: "worklist needs --database, or CENSUS_DATABASE") }
        guard run >= 0 else { throw .validationFailed(reason: "--run \(run) is no run") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let asked = run == 0 ? nil : Census.Run.ID(run)
            let session = try await Census.Server.CLI.session(database)
            let findings: [Census.Finding]
            let kinds: [Census.Kind]
            let worklist: Census.Worklist
            do throws(Census.Server.Error) {
                (findings, kinds, worklist) = try await session.worklist(in: asked)
            } catch {
                await session.close()
                throw error
            }
            await session.close()
            for item in worklist.items { print(Self.line(item).serialize()) }
            for line in Self.summary(of: worklist, findings: findings, kinds: kinds) { Census.Server.CLI.say(line) }
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }

    public static func summary(of worklist: Census.Worklist, findings: [Census.Finding], kinds: [Census.Kind]) -> [Swift.String] {
        var lines = Census.Rule.allCases
            .map { Census.Finding.Count(of: $0, in: findings) }
            .filter { $0.findings != 0 }
            .map(\.description)
        if !kinds.isEmpty {
            let standings = Census.Kind.Standing.allCases
                .map { standing in "\(kinds.count { $0.standing == standing }) \(standing)" }
                .joined(separator: ", ")
            lines.append("kinds: \(kinds.count) packages: \(standings)")
        }
        lines.append("\(worklist.items.count) items in \(Swift.Set(worklist.items.map(\.package)).count) packages")
        if let uncomputed = worklist.uncomputed { lines.append("\(uncomputed.count) more with no action computed") }
        if let shapes = worklist.sameShapes { lines.append("\(shapes.count) bodies that only share a shape with another, no body copy") }
        return lines
    }
}

extension Census.Server.CLI.Worklist {
    static func line(_ item: Census.Worklist.Item) -> JSON {
        let source: (Swift.String, JSON) =
            switch item.source {
            case .rule(let rule): ("rule", rule.json)
            case .signal(let signal): ("signal", signal.json)
            }
        return .object([
            source,
            ("package", .string(item.package.underlying)),
            ("action", .string(item.action)),
            ("detail", .string(item.detail)),
        ])
    }
}
