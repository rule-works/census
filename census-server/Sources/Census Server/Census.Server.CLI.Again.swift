public import Census
import Census_Refresh
public import Command
import File_System
import JSON
import Product_Macro
import Tagged

extension Census.Server.CLI {
    @Memberwise
    public struct Again: Swift.Sendable, Command::Command.`Protocol` {
        public var checks: Swift.String = ""
        public var held: Swift.String = ""
        public var pushed: Swift.String = ""
        public var output: Swift.String = ""
    }
}

extension Census.Server.CLI.Again {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "again",
            abstract: "Choose the checks to run again: those red at an older commit than the repository's head, of repositories pushed lately.",
            discussion: """
                --checks is what rule.codes answers at repositories/checks.json, --held what it answers when asked \
                what it holds, and --pushed the repositories pushed lately, one owner/name a line. A check is run \
                again when it is red, the commit it was measured at is not the head the census holds, and its \
                repository is in --pushed. Each is run by the sweep of its platform: linux-release (with the \
                allocations, validate, readme, interface, coverage, conformances, laws and hidden checks), linux-default, \
                windows and embedded. Linux and lint are measured after every push already, and no check of a hosted \
                macOS runner is run again. Standard output gets {"<sweep>": ["name", …]}. With --output the line \
                <sweep>=<names separated by spaces> is added to that file for each of the four sweeps, empty when \
                there is nothing for it, as GitHub's step outputs take them.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(\.checks, name: .long(.literal("checks")), placeholder: "file", help: .init(abstract: "The census's checks, as it answers them."))
            Command::Command.Option(\.held, name: .long(.literal("held")), placeholder: "file", help: .init(abstract: "What the census holds, as it answers."))
            Command::Command.Option(\.pushed, name: .long(.literal("pushed")), placeholder: "file", help: .init(abstract: "The repositories pushed lately, owner/name a line."))
            Command::Command.Option(\.output, name: .long(.literal("output")), placeholder: "file", help: .init(abstract: "A file of step outputs to add one line a sweep to."))
        }
    }

    /// The sweeps a check is run again by, in the order they are written.
    static let sweeps: [Census.Check.Kind] = [.linuxRelease, .linuxDefault, .windows, .embedded]

    public mutating func validate() throws(Command::Command.Error) {
        guard !checks.isEmpty, !held.isEmpty, !pushed.isEmpty else { throw .validationFailed(reason: "again needs --checks, --held and --pushed") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let answered = try Census.Server.CLI.Record.json(try await Census.Server.CLI.Read.bytes(of: checks, option: "--checks"), file: checks)
            guard let rows = answered.array else { throw .configuration("--checks \(checks) is not the list of checks a census answers") }
            let holding = try await Census.Server.CLI.Read.holding(held)
            let lines = Swift.String(decoding: try await Census.Server.CLI.Read.bytes(of: pushed, option: "--pushed"), as: Swift.UTF8.self)
            let chosen = [Census.Check.Kind: [Swift.String]](
                again: rows.compactMap(Measured.init),
                heads: .init(holding.heads.map { ($0.key.underlying.lowercased(), $0.value) }) { first, _ in first },
                pushed: .init(lines.split(whereSeparator: \.isWhitespace).map { $0.lowercased() })
            )
            let named = Self.sweeps.map { (sweep: $0.rawValue, names: chosen[$0] ?? []) }
            print(JSON.object(named.map { ($0.sweep, JSON.array($0.names.map(JSON.string))) }).serialize())
            guard !output.isEmpty else { return }
            let path = try Census.Server.CLI.path(output, option: "--output")
            let earlier = File.System.Stat.exists(at: path) ? try await Census.Server.CLI.Read.bytes(of: output, option: "--output") : []
            let added = named.map { "\($0.sweep)=\($0.names.joined(separator: " "))\n" }.joined()
            try await Census.Server.CLI.Read.write(earlier + Swift.Array(added.utf8), to: output)
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Again {
    /// One check as the census answers it: the repository, the commit it was measured at, its kind and its state.
    struct Measured: Swift.Sendable, Swift.Equatable {
        let repository: Swift.String
        let head: Swift.String
        let kind: Census.Check.Kind
        let state: Census.Check.State
    }
}

extension Census.Server.CLI.Again.Measured {
    /// Nil for a kind or a state this census does not know: a newer one is not run again by guess.
    init?(_ row: JSON) {
        guard
            let kind = Census.Check.Kind(rawValue: Swift.String(row["kind"])),
            let state = Census.Check.State(rawValue: Swift.String(row["state"]))
        else { return nil }
        self.init(repository: Swift.String(row["repository"]), head: Swift.String(row["head"]), kind: kind, state: state)
    }
}

extension Census.Check.Kind {
    /// The sweep that runs a check of this kind again; nil where none does.
    init?(again kind: Self) {
        switch kind {
        case .linuxRelease, .allocations, .validate, .readme, .interface, .coverage, .conformances, .laws, .hidden: self = .linuxRelease
        case .linuxDefault, .windows, .embedded: self = kind
        case .linux, .lint, .macos, .hops, .settings, .growth, .replay, .ios, .tvos, .watchos, .visionos: return nil
        }
    }
}

extension [Census.Check.Kind: [Swift.String]] {
    /// For each sweep, the names (without their owner) of the repositories to run it for. `heads` and `pushed` name
    /// repositories as owner/name in lowercase.
    init(again checks: [Census.Server.CLI.Again.Measured], heads: [Swift.String: Swift.String], pushed: Swift.Set<Swift.String>) {
        var chosen: [Census.Check.Kind: Swift.Set<Swift.String>] = [:]
        for check in checks {
            let repository = check.repository.lowercased()
            guard
                check.state == .red,
                pushed.contains(repository),
                let head = heads[repository], head != check.head,
                let sweep = Census.Check.Kind(again: check.kind),
                let name = check.repository.split(separator: "/").last
            else { continue }
            chosen[sweep, default: []].insert(Swift.String(name))
        }
        self = chosen.mapValues { $0.sorted() }
    }
}
