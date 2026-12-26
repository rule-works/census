import Byte
public import Census
public import Command
import Git
import GitHub_API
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
    @Memberwise
    public struct Settings: Swift.Sendable, Command::Command.`Protocol` {
        public var work: Swift.String = "work"
        public var owner: Swift.String = ""
        public var slice: Swift.Int = 0
        public var slices: Swift.Int = 1
        public var only: [Swift.String] = []
        public var also: [Swift.String] = []
        public var inventory: Swift.String = ""
    }
}

extension Census.Server.CLI.Settings {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "settings",
            abstract: "Read from GitHub whether each repository has a description and the standard ci.yml.",
            discussion: """
                --work holds heads.json, the sweep's repositories with their owners and heads. For each repository of \
                one slice of it, or of those --only names (as name or owner/name), and of each public repository that \
                --inventory holds of an owner --also names, it takes the description --inventory holds, and asks GitHub for the repository, at \
                the owner its line names (--owner for a line that names none), only where the inventory holds none. Of a repository that holds a root Package.swift and whose class in \
                --inventory is a library or control, or is not stated, it reads .github/workflows/ci.yml at its head \
                from raw.githubusercontent.com and compares it with the standard one, which may pass inputs to the \
                shared workflow and add jobs of its own. The token is asked per owner: MACOS_READ_<OWNER>, else GH_TOKEN, else what gh answers for that owner; \
                it needs no admin rights. It writes one line for each repository to <work>/settings-1.jsonl, the lines \
                census record reads as the check settings: green when the description is there and ci.yml is the \
                standard one or was not asked, red with what is missing, notrun when GitHub did not answer. It sets \
                nothing. With --slices n the sorted names are read in n slices and --slice says which, so that one run \
                asks GitHub few enough questions for the token's hourly limit.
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
                help: .init(abstract: "Read the public repositories of this owner too that --inventory holds and heads.json does not; repeatable.")
            )
            Command::Command.Option(
                \.inventory,
                name: .long(.literal("inventory")),
                placeholder: "url",
                help: .init(abstract: "Where census's inventory states each repository's class and description; <CENSUS_SITE>/repositories/placement.json when not given.")
            )
        }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let directory = try Census.Server.CLI.directory(work, option: "--work")
            let file = "\(directory.string)/heads.json"
            let heads = Self.heads(owner: owner, try Census.Server.CLI.Record.json(try await Census.Server.CLI.Read.bytes(of: file, option: "--work"), file: "heads.json"))
            let network = HTTP.Client.network(limit: 33_554_432, timeout: .seconds(60))
            var accesses: [Swift.String: (github: GitHub.API, own: Swift.Bool)] = [:]
            var unread: Swift.Set<Swift.String> = []
            let http = HTTP.Client.network(limit: 33_554_432, timeout: .seconds(60))
            if inventory.isEmpty { inventory = Census.Server.CLI.site("repositories/placement.json") }
            let placements = try await Census.Server.Placement.held(from: inventory, http: http)
            let names = Self.chosen(Swift.Array(heads.values) + Self.unswept(placements, owners: also, beside: heads), only: only, slice: slice, of: slices)
            let classes = Self.classes(placements)
            let descriptions = Self.descriptions(placements)
            let hidden = Swift.Set(placements.filter { $0.visibility != .public }.map { "\($0.repository)".lowercased() })
            var lines = ""
            let holds = Census.Server.Settings.fails()
            var counts: [Swift.String: Swift.Int] = [:]
            for head in names {
                let access: (github: GitHub.API, own: Swift.Bool)
                if let held = accesses[head.owner] {
                    access = held
                } else {
                    let token = try Census.Server.Token.read(for: .init(head.owner))
                    access = (try token.api(over: network), token.own)
                    accesses[head.owner] = access
                }
                let github = access.github
                let line = await Self.line(of: head, described: descriptions[head.repository.lowercased()], github: github) { sha in
                    await Self.workflow(class: classes[head.repository.lowercased()]) { path in
                        await Self.file(path, owner: head.owner, name: head.name, sha: sha, http: http)
                    }
                }
                guard let line = line.map({ Census.Server.Settings.counted($0, holds: holds) }) else {
                    print("\(head.repository): its commit is not known, so it has no line")
                    continue
                }
                if !access.own, "\(line.check.state)" == "notrun", hidden.contains(head.repository.lowercased()),
                    unread.insert(head.owner).inserted
                {
                    Census.Server.CLI.say("the private repositories of \(head.owner) were not read: its token may be another owner's")
                }
                counts["\(line.check.state)", default: 0] += 1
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

    static func unswept(_ placements: [Census.Placement], owners: [Swift.String], beside heads: [Swift.String: Head]) -> [Head] {
        let owners = Swift.Set(owners.map { $0.lowercased() })
        let swept = Swift.Set(heads.keys.map { $0.lowercased() })
        return placements.filter {
            $0.visibility == .public && !$0.archived && owners.contains($0.repository.owner.description.lowercased())
                && !swept.contains($0.repository.description.lowercased())
        }.map { Head(owner: "\($0.repository.owner)", name: "\($0.repository.name)", sha: "") }
    }

    static func chosen(_ heads: [Head], only: [Swift.String], slice: Swift.Int, of slices: Swift.Int) -> [Head] {
        let held = Swift.Dictionary(heads.map { ($0.repository, $0) }, uniquingKeysWith: { first, _ in first })
        let only = only.flatMap { $0.split(separator: " ").map(Swift.String.init) }
        let names =
            only.isEmpty
            ? Census.Server.Settings.slice(Swift.Array(held.keys), number: slice, of: slices)
            : held.values.filter { only.contains($0.repository) || only.contains($0.name) }.map(\.repository).sorted()
        return names.compactMap { held[$0] }
    }

    static func line(
        of head: Head,
        described: Swift.String? = nil,
        github: GitHub.API,
        workflow: (Swift.String) async -> Census.Server.Settings.Workflow?
    ) async -> Sweep::Sweep.Settings? {
        var commit = Git.Object.ID(rawValue: head.sha)
        guard let repository = GitHub.API.Repository.Slug(head.repository) else {
            return commit.map { Census.Server.Settings.notrun(owner: head.owner, name: head.name, sha: $0, detail: "\(head.repository) is no repository") }
        }
        do throws(GitHub.API.Failure) {
            let sha: Git.Object.ID
            if let commit { sha = commit } else { sha = try await github.branches.head(repository, name: "main").commit }
            commit = sha
            let description: Swift.String?
            if let described { description = described } else { description = try await github.repositories.metadata(repository).description }
            let settings = Census.Server.Settings(description: description, workflow: await workflow(sha.description))
            return settings.line(owner: head.owner, name: head.name, sha: sha)
        } catch {
            return commit.map { Census.Server.Settings.notrun(owner: head.owner, name: head.name, sha: $0, detail: "GitHub did not answer about \(repository): \(error)") }
        }
    }

    static func classes(_ placements: [Census.Placement]) -> [Swift.String: Census.Repository.Class] {
        Swift.Dictionary(
            placements.compactMap { placement in placement.class.map { ("\(placement.repository)".lowercased(), $0) } },
            uniquingKeysWith: { first, _ in first }
        )
    }

    static func descriptions(_ placements: [Census.Placement]) -> [Swift.String: Swift.String] {
        Swift.Dictionary(
            placements.compactMap { placement in placement.description.map { ("\(placement.repository)".lowercased(), $0) } }
                .filter { !$0.1.allSatisfy(\.isWhitespace) },
            uniquingKeysWith: { first, _ in first }
        )
    }

    static func workflow(
        class stated: Census.Repository.Class?,
        file: (Swift.String) async -> File
    ) async -> Census.Server.Settings.Workflow? {
        if let stated, !Census.Repository.Class.integrated.contains(stated) { return nil }
        switch await file("Package.swift") {
        case .holds: break
        case .absent: return nil
        case .unanswered: return .unanswered
        }
        switch await file(".github/workflows/ci.yml") {
        case .holds(let text): return Census.Server.Settings.workflow(of: text)
        case .absent: return Census.Server.Settings.workflow(of: nil)
        case .unanswered: return .unanswered
        }
    }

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

extension Census.Server.CLI.Settings {
    @Memberwise
    public struct Head: Swift.Sendable, Swift.Equatable {
        public var owner: Swift.String
        public var name: Swift.String
        public var sha: Swift.String

        public var repository: Swift.String { "\(owner)/\(name)" }
    }
}
