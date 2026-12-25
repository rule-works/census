import Cardinal
public import Census
import Census_Inventory
import File_System
public import Command
import GitHub_API
import HTTP
import HTTP_Client
import HTTP_Client_Network
import JSON
import Product_Macro
import Tagged

extension Census.Server.CLI {
    @Memberwise
    public struct Fork: Swift.Sendable, Command::Command.`Protocol` {
        public var database: Swift.String = ""
        public var inventory: Swift.String = ""
        public var out: Swift.String = ""
        public var repository: Swift.String = ""
        public var readme: Swift.String = ""
        public var readmes: Swift.String = ""
        public var tests: Swift.Int = -1
        public var passing: Swift.Int = -1
    }
}

extension Census.Server.CLI.Fork {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "fork",
            abstract: "State what a fork's test run and README say of it: the upstream's tests, how many pass, and the accepted differences.",
            discussion: """
                The fork is the repository --repository names, of class fork, as the database holds it, else as \
                census's inventory holds it, as --inventory serves it. --tests and --passing are the counts of the \
                fork's latest test run: how many tests of its upstream ran, and how many passed. --readme is the fork's \
                README as a file: each item of the list under its heading "What differs …" or "Accepted differences" \
                is one accepted difference, but an item "fallback `Module.name`: …" is none: it names an input the fork \
                still sends to its upstream's engine, and is kept apart under fallbacks; a README without that heading states none, and what was stated stays. What \
                else is stated of the fork stays. With --out the fork is written to that file as a listing that \
                removes none, for `census post --kind placement`; else it is stored in the database. One line goes to \
                standard output: repository, upstream-tests, upstream-passing, differences and fallbacks, as far as they are held.

                --readmes is a folder that holds the README of each fork as <owner>/<name>.md, in small letters. Every fork \
                of the inventory that is not archived and has a file there, whose README's items are not the differences \
                and fallbacks held, is stated with the items of its README alone, none where it has no such heading. \
                --readmes takes no --repository, --readme, --tests or --passing and needs --out, which is written only where \
                a fork differs. One line goes to standard output for each such fork: its repository.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(
                \.database,
                name: .long(.literal("database")),
                placeholder: "url-or-file",
                help: .init(abstract: "postgres://user@host:port/database, with the password in POSTGRES_PASSWORD, or the path of a SQLite file."),
                environment: "CENSUS_DATABASE"
            )
            Command::Command.Option(
                \.inventory,
                name: .long(.literal("inventory")),
                placeholder: "url",
                help: .init(abstract: "Where census's inventory names its forks, when no database is named; <CENSUS_SITE>/repositories/placement.json when not given.")
            )
            Command::Command.Option(\.out, name: .long(.literal("out")), placeholder: "file", help: .init(abstract: "Write the fork to this file instead of storing it."))
            Command::Command.Option(\.repository, name: .long(.literal("repository")), placeholder: "owner/name", help: .init(abstract: "The fork."))
            Command::Command.Option(\.readme, name: .long(.literal("readme")), placeholder: "file", help: .init(abstract: "The fork's README, for its accepted differences."))
            Command::Command.Option(
                \.readmes,
                name: .long(.literal("readmes")),
                placeholder: "folder",
                help: .init(abstract: "The forks' READMEs, to restate each fork whose differences are not the ones held.")
            )
            Command::Command.Option(\.tests, name: .long(.literal("tests")), placeholder: "count", help: .init(abstract: "How many tests of the upstream the fork's latest test run ran."))
            Command::Command.Option(\.passing, name: .long(.literal("passing")), placeholder: "count", help: .init(abstract: "How many of them passed."))
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        if inventory.isEmpty { inventory = Census.Server.CLI.site("repositories/placement.json") }
        if !readmes.isEmpty {
            guard repository.isEmpty, readme.isEmpty, tests < 0, passing < 0 else {
                throw .validationFailed(reason: "--readmes takes no --repository, --readme, --tests or --passing")
            }
            guard !out.isEmpty else { throw .validationFailed(reason: "--readmes needs --out") }
            guard !database.isEmpty || !inventory.isEmpty else { throw .validationFailed(reason: "fork needs --database, --inventory or CENSUS_SITE") }
            return
        }
        guard GitHub.API.Repository.Slug(repository) != nil else { throw .validationFailed(reason: "fork needs --repository owner/name") }
        guard !out.isEmpty || !database.isEmpty else { throw .validationFailed(reason: "fork needs --out, or --database or CENSUS_DATABASE") }
        guard !database.isEmpty || !inventory.isEmpty else { throw .validationFailed(reason: "fork needs --database, --inventory or CENSUS_SITE") }
        guard (tests < 0) == (passing < 0) else { throw .validationFailed(reason: "fork needs --tests and --passing together") }
        guard passing <= tests else { throw .validationFailed(reason: "--passing is at most --tests") }
        guard tests >= 0 || !readme.isEmpty else { throw .validationFailed(reason: "fork needs --tests with --passing, or --readme") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let text: Swift.String? =
                readme.isEmpty ? nil : Swift.String(decoding: try await Census.Server.CLI.Read.bytes(of: readme, option: "--readme"), as: Swift.UTF8.self)
            let session: Census.Server.Session? = database.isEmpty ? nil : try await Census.Server.CLI.session(database)
            do throws(Census.Server.Error) {
                let held: [Census.Placement] =
                    if let session {
                        try await session.placements()
                    } else {
                        try await Census.Server.Placement.held(from: inventory, http: HTTP.Client.network(limit: 33_554_432, timeout: .seconds(120)))
                    }
                guard readmes.isEmpty else {
                    try await restate(among: held)
                    await session?.close()
                    return
                }
                guard let fork = Self.fork(repository, among: held) else {
                    throw Census.Server.Error.configuration("census's inventory holds no fork \(repository)")
                }
                let stated = Self.stating(tests: tests, passing: passing, readme: text, of: fork)
                let listing = Census.Placement.Listing(owners: [stated.repository.owner], placements: [stated], at: Census.Server.Clock.now(), complete: false)
                if out.isEmpty, let session {
                    _ = try await session.place(listing)
                } else {
                    try await Census.Server.CLI.Read.write(Swift.Array(JSON(listing).serialize().utf8), to: out)
                }
                var line: [(Swift.String, JSON)] = [("repository", .string(stated.repository.description))]
                if let proof = stated.statement.proof {
                    line.append(("upstream-tests", .number(Swift.Int(clamping: proof.tests))))
                    line.append(("upstream-passing", .number(Swift.Int(clamping: proof.passing))))
                }
                if let differences = stated.statement.differences { line.append(("differences", .array(differences.map(JSON.string)))) }
                if !stated.statement.fallbacks.isEmpty { line.append(("fallbacks", .array(stated.statement.fallbacks.map(JSON.string)))) }
                print(JSON.object(line).serialize())
            } catch {
                await session?.close()
                throw error
            }
            await session?.close()
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Fork {
    private func restate(among held: [Census.Placement]) async throws(Census.Server.Error) {
        var differing: [Census.Placement] = []
        for fork in held where fork.statement.class == .fork && !fork.archived {
            let file = "\(readmes)/\(fork.repository.description.lowercased()).md"
            guard File.System.Stat.exists(at: try Census.Server.CLI.path(file, option: "--readmes")) else { continue }
            let text = Swift.String(decoding: try await Census.Server.CLI.Read.bytes(of: file, option: "--readmes"), as: Swift.UTF8.self)
            if let stated = Self.restating(readme: text, of: fork) { differing.append(stated) }
        }
        guard !differing.isEmpty else { return }
        var owners = [differing[0].repository.owner]
        for stated in differing where !owners.contains(stated.repository.owner) { owners.append(stated.repository.owner) }
        let listing = Census.Placement.Listing(owners: owners, placements: differing, at: Census.Server.Clock.now(), complete: false)
        try await Census.Server.CLI.Read.write(Swift.Array(JSON(listing).serialize().utf8), to: out)
        for stated in differing { print(stated.repository.description) }
    }

    public static func restating(readme: Swift.String, of fork: Census.Placement) -> Census.Placement? {
        var statement = Census.Repository.Statement()
        statement.listed = Census.Repository.Statement.differences(readme: readme) ?? []
        guard statement.differences != fork.statement.differences ?? [] || statement.fallbacks != fork.statement.fallbacks else { return nil }
        return .init(repository: fork.repository, visibility: fork.visibility, archived: fork.archived, description: fork.description, statement: statement, id: fork.id)
    }

    public static func fork(_ repository: Swift.String, among held: [Census.Placement]) -> Census.Placement? {
        held.first { $0.statement.class == .fork && $0.repository.description.lowercased() == repository.lowercased() }
    }

    public static func stating(tests: Swift.Int, passing: Swift.Int, readme: Swift.String?, of fork: Census.Placement) -> Census.Placement {
        var statement = Census.Repository.Statement()
        if let ran = Swift.UInt(exactly: tests), let passed = Swift.UInt(exactly: passing),
            let proof = Census.Repository.Statement.Proof(tests: Cardinal(ran), passing: Cardinal(passed))
        {
            statement.proof = proof
        }
        if let differences = readme.flatMap(Census.Repository.Statement.differences(readme:)) { statement.listed = differences }
        return .init(repository: fork.repository, visibility: fork.visibility, archived: fork.archived, description: fork.description, statement: statement, id: fork.id)
    }
}
