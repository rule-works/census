import Byte
public import Census
public import Command
import Git
import GitHub
import HTTP
import HTTP_Client
import HTTP_Client_Network
import IETF_RFC_3986
import IETF_RFC_9110
public import JSON
import Path
import Product_Macro
import Sweep

extension Census.Server.CLI {
    /// `census settings`: the check settings of one slice of a sweep's repositories, read back from GitHub, and with
    /// `--apply` private vulnerability reporting and secret scanning set there first.
    @Memberwise
    public struct Settings: Swift.Sendable, Command::Command.`Protocol` {
        public var work: Swift.String = "work"
        public var owner: Swift.String = ""
        public var slice: Swift.Int = 0
        public var slices: Swift.Int = 1
        public var only: [Swift.String] = []
        /// The owners whose public repositories are read too, though heads.json does not hold them.
        public var also: [Swift.String] = []
        /// Whether what a repository lacks is set.
        public var apply: Swift.Bool = false
        /// Accepted and not used: the sweep's workflow still passes it.
        public var organizations: [Swift.String] = []
        /// Where census's inventory states each repository's class; the site's when empty.
        public var inventory: Swift.String = ""
    }
}

extension Census.Server.CLI.Settings {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "settings",
            abstract: "Read from GitHub whether main and the tags are protected and private vulnerability reporting and secret scanning are on, and set the last two with --apply.",
            discussion: """
                --work holds heads.json, the sweep's repositories with their owners and heads. For each repository of \
                one slice of it, or of those --only names (as name or owner/name), and of each public repository of an \
                owner --also names, it asks GitHub, at the owner its line names (--owner for \
                a line that names none), four questions any reader of a public repository may ask: \
                rules/branches/main, rulesets?includes_parents=true with each active ruleset of the tags, \
                private-vulnerability-reporting and the repository itself. The tags are protected when one active \
                ruleset covers every tag, forbids creation, update and deletion, and cannot be passed by the token. Of a repository that holds a root Package.swift and whose class in --inventory is a \
                library or control, or is not stated, it reads .github/workflows/ci.yml at its head from \
                raw.githubusercontent.com and compares it with the standard one, which may pass inputs to the shared \
                workflow and add jobs of its own. The token is the owner's own, SETTINGS_TOKEN_RULE_CODES for rule-codes, or \
                else GH_TOKEN, or else what gh auth token prints. It writes one line for \
                each repository to <work>/settings-1.jsonl, the lines census record reads as the check settings: \
                green when all that is known is set, red with what is not, notrun when GitHub did not answer. GitHub \
                tells only a token with admin rights whether secret scanning is on; without it the line says that \
                secret scanning is not known. Without --apply it sets nothing. With --apply it first turns on private \
                vulnerability reporting and secret scanning where they are off, and then reads the repository back. It \
                writes no ruleset: a protection that is missing is named and the line is red. A setting GitHub refuses \
                is named in the detail too. With --slices n the sorted names are read in n \
                slices and --slice says which, so that one run asks GitHub few enough questions for the token's \
                hourly limit.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(\.work, name: .long(.literal("work")), placeholder: "directory", help: .init(abstract: "The sweep's work directory (default: work)."))
            Command::Command.Option(\.owner, name: .long(.literal("owner")), placeholder: "organization", help: .init(abstract: "The owner of a repository whose line in heads.json names none."))
            Command::Command.Option(\.slice, name: .long(.literal("slice")), placeholder: "number", help: .init(abstract: "The slice to read, counted from 0 (default: 0)."))
            Command::Command.Option(\.slices, name: .long(.literal("slices")), placeholder: "count", help: .init(abstract: "How many slices the names are read in (default: 1, every name)."))
            Command::Command.Option.Many(
                \.only,
                name: .long(.literal("only")),
                placeholder: "repository",
                help: .init(abstract: "Read these repositories only, separated by spaces; repeatable. Empty names none.")
            )
            Command::Command.Option.Many(
                \.also,
                name: .long(.literal("also")),
                placeholder: "owner",
                help: .init(abstract: "Read the public repositories of this owner too, which heads.json does not hold; repeatable.")
            )
            Command::Command.Flag(\.apply, name: .long(.literal("apply")), help: .init(abstract: "Turn on private vulnerability reporting and secret scanning before reading a repository back."))
            Command::Command.Option.Many(
                \.organizations,
                name: .long(.literal("organization")),
                placeholder: "organization",
                help: .init(abstract: "Does nothing; repeatable.")
            )
            Command::Command.Option(\.inventory, name: .long(.literal("inventory")), placeholder: "url", help: .init(abstract: "Where census's inventory states each repository's class; <CENSUS_SITE>/repositories/placement.json when not given."))
        }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let directory = try Census.Server.CLI.directory(work, option: "--work")
            let file = "\(directory.string)/heads.json"
            var heads = Self.heads(owner: owner, try Census.Server.CLI.Record.json(try await Census.Server.CLI.Read.bytes(of: file, option: "--work"), file: "heads.json"))
            var clients: [Swift.String: GitHub.API] = [:]
            func client(_ owner: Swift.String) throws(Census.Server.Error) -> GitHub.API {
                if let held = clients[owner] { return held }
                let token = if let own = Census.Server.Token.settings(of: owner) { own } else { try Census.Server.Token.read() }
                let made = try token.api(over: .network(limit: 33_554_432, timeout: .seconds(60)))
                clients[owner] = made
                return made
            }
            for owner in also {
                let listed = try await Census.Server.Placement.entries(of: .init(owner), public: true, github: try client(owner))
                guard listed.kind != nil else { throw .configuration("--also \(owner): GitHub knows no such owner") }
                for entry in listed.entries where !entry.archived && !entry.empty {
                    let head = Head(owner: owner, name: "\(entry.name)", sha: "")
                    if heads[head.repository] == nil { heads[head.repository] = head }
                }
            }
            let names = Self.chosen(Swift.Array(heads.values), only: only, slice: slice, of: slices)
            let http = HTTP.Client.network(limit: 33_554_432, timeout: .seconds(60))
            if inventory.isEmpty { inventory = Census.Server.CLI.site("repositories/placement.json") }
            let classes = Self.classes(try await Census.Server.Placement.held(from: inventory, http: http))
            var lines = ""
            var counts: [Swift.String: Swift.Int] = [:]
            for head in names {
                let github = try client(head.owner)
                let line = await Self.line(of: head, applying: apply, github: github) { sha in
                    await Self.workflow(class: classes[head.repository.lowercased()]) { path in
                        await Self.file(path, owner: head.owner, name: head.name, sha: sha, http: http)
                    }
                }
                guard let line else {
                    print("\(head.repository): its commit is not known, so it has no line")
                    continue
                }
                counts[line.check.state.rawValue, default: 0] += 1
                lines += line.json.serialize() + "\n"
                print("\(head.repository): settings \(line.check.state) (\(line.check.detail))")
            }
            try await Census.Server.CLI.Read.write(Swift.Array(lines.utf8), to: "\(directory.string)/settings-1.jsonl")
            print("settings of \(names.count) repositories: \(counts.keys.sorted().map { "\($0) \(counts[$0] ?? 0)" }.joined(separator: ", "))")
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Settings {
    /// A repository `heads.json` names: its owner, its name and its head.
    @Memberwise
    public struct Head: Swift.Sendable, Swift.Equatable {
        public var owner: Swift.String
        public var name: Swift.String
        public var sha: Swift.String

        /// The repository as `owner/name`.
        public var repository: Swift.String { "\(owner)/\(name)" }
    }

    /// The head of each repository `heads.json` names, by the repository's `owner/name`, at the owner its line names, or at
    /// `owner` when it names none.
    public static func heads(owner: Swift.String = "", _ document: JSON) -> [Swift.String: Head] {
        var heads: [Swift.String: Head] = [:]
        for line in document.array ?? [] {
            let name = Swift.String(line["name"])
            let named = Swift.String(line["owner"])
            let head = Head(owner: named.isEmpty ? owner : named, name: name, sha: Swift.String(line["sha"]))
            heads[head.repository] = head
        }
        return heads
    }

    /// The repositories a run reads, sorted: those `only` names, as `name` or `owner/name`, or else one slice of all.
    static func chosen(_ heads: [Head], only: [Swift.String], slice: Swift.Int, of slices: Swift.Int) -> [Head] {
        let held = Swift.Dictionary(heads.map { ($0.repository, $0) }, uniquingKeysWith: { first, _ in first })
        let only = only.flatMap { $0.split(separator: " ").map(Swift.String.init) }
        let names =
            only.isEmpty
            ? Census.Server.Settings.slice(Swift.Array(held.keys), number: slice, of: slices)
            : held.values.filter { only.contains($0.repository) || only.contains($0.name) }.map(\.repository).sorted()
        return names.compactMap { held[$0] }
    }

    /// The line of the repository `head` names, from what `github` answers; notrun when it does not. With `applying`,
    /// private vulnerability reporting and secret scanning are turned on first and the settings are read again. A head without a commit is read at the
    /// head of main; one whose commit stays unknown has no line. `workflow` says how its `ci.yml` stands at a commit.
    static func line(
        of head: Head,
        applying: Swift.Bool,
        github: GitHub.API,
        workflow: (Swift.String) async -> Census.Server.Settings.Workflow?
    ) async -> Sweep::Sweep.Settings? {
        var commit = Git.Object.ID(rawValue: head.sha)
        guard let repository = GitHub.Repository.Slug(head.repository) else {
            return commit.map { Census.Server.Settings.notrun(owner: head.owner, name: head.name, sha: $0, detail: "\(head.repository) is no repository") }
        }
        do throws(GitHub.Failure) {
            let sha: Git.Object.ID
            if let commit { sha = commit } else { sha = try await github.branches.head(repository, name: "main").commit }
            commit = sha
            let file = await workflow(sha.description)
            var settings = try await Self.read(repository, workflow: file, github: github.repositories)
            var failures: [Swift.String] = []
            if applying, !settings.reporting || settings.scanning != true {
                failures = await settings.set(of: repository, github: github.repositories)
                settings = try await Self.read(repository, workflow: file, github: github.repositories)
            }
            return settings.line(owner: head.owner, name: head.name, sha: sha, failures: failures)
        } catch {
            return commit.map { Census.Server.Settings.notrun(owner: head.owner, name: head.name, sha: $0, detail: "GitHub did not answer about \(repository): \(error)") }
        }
    }

    /// The settings of `repository`, as GitHub answers them now.
    static func read(
        _ repository: GitHub.Repository.Slug,
        workflow: Census.Server.Settings.Workflow?,
        github: GitHub.Repositories
    ) async throws(GitHub.Failure) -> Census.Server.Settings {
        let metadata = try await github.metadata(repository)
        var tags: [GitHub.Ruleset.Detail] = []
        for held in try await github.rulesets(repository, parents: true).items where held.target == "tag" && held.enforcement == "active" {
            tags.append(try await github.ruleset(repository, id: held.id))
        }
        return Census.Server.Settings(
            rules: try await github.rules(repository, branch: "main").items,
            rulesets: tags,
            reporting: try await github.reporting(repository),
            security: metadata.security,
            description: metadata.description,
            workflow: workflow
        )
    }

    /// A file of a repository as raw.githubusercontent.com answers it.
    enum File: Swift.Sendable, Swift.Equatable {
        case holds(Swift.String)
        case absent
        case unanswered
    }

    /// The class of each repository the inventory states one for, by its `owner/name` in lower case.
    static func classes(_ placements: [Census.Placement]) -> [Swift.String: Census.Repository.Class] {
        Swift.Dictionary(
            placements.compactMap { placement in placement.class.map { ("\(placement.repository)".lowercased(), $0) } },
            uniquingKeysWith: { first, _ in first }
        )
    }

    /// How the `ci.yml` of a repository of class `stated` (nil when none is stated) stands against the standard one,
    /// `file` reading a path of it. It is asked only of a repository that holds a root `Package.swift` and whose class
    /// is integrated or not stated; nil when it is not asked, or when GitHub did not answer.
    static func workflow(
        class stated: Census.Repository.Class?,
        file: (Swift.String) async -> File
    ) async -> Census.Server.Settings.Workflow? {
        if let stated, !Census.Repository.Class.integrated.contains(stated) { return nil }
        guard case .holds = await file("Package.swift") else { return nil }
        switch await file(".github/workflows/ci.yml") {
        case .holds(let text): return Census.Server.Settings.workflow(of: text)
        case .absent: return Census.Server.Settings.workflow(of: nil)
        case .unanswered: return nil
        }
    }

    /// The file `path` of `owner`/`name` at `sha` (else at main), read from raw.githubusercontent.com, which a reader
    /// of a public repository may ask.
    static func file(_ path: Swift.String, owner: Swift.String, name: Swift.String, sha: Swift.String, http: HTTP.Client) async -> File {
        let address = "https://raw.githubusercontent.com/\(owner)/\(name)/\(sha.isEmpty ? "main" : sha)/\(path)"
        guard let resource = try? IETF.RFC.`3986`.URI(address) else { return .unanswered }
        var headers = IETF.RFC.`9110`.Message.Headers()
        guard (try? headers.append(.init(name: "User-Agent", value: "census"))) != nil else { return .unanswered }
        let message = IETF.RFC.`9110`.Message.Request<[Byte]>(method: .get, target: .resource(resource), headers: headers, content: nil)
        guard let response = try? await http.send(message) else { return .unanswered }
        if response.status.code == 404 { return .absent }
        guard response.status.isSuccessful else { return .unanswered }
        return .holds(Swift.String(decoding: (response.content ?? []).map(\.underlying), as: Swift.UTF8.self))
    }
}
