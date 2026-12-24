import Async_Fanout
import Byte
public import Census
import Census_Inventory
import Census_Reader
import Census_Refresh
public import Command
import File_System
import Git
import GitHub_API
import JSON
import Product_Macro
import Tagged
import Thread
import Time

extension Census.Server.CLI {
    @Memberwise
    public struct Read: Swift.Sendable, Command::Command.`Protocol` {
        public var cache: Swift.String = ""
        public var heads: Swift.String = ""
        public var held: Swift.String = ""
        public var at: Swift.String = ""
        public var out: Swift.String = ""
        public var documents: Swift.Int = 10
        public var remote: Swift.String = "https://github.com/"
        public var scratch: Swift.String = ""
        public var jobs: Swift.Int = 4
    }
}

extension Census.Server.CLI.Read {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "read",
            abstract: "Read the repositories a census does not hold at their pushed heads, and write them as documents.",
            discussion: """
                --heads is the file `rule codes sweep heads` writes: the fleet's pushed heads, each with the one line \
                GitHub shows of the repository, [{"owner", "name", "sha", "description"}]. --held is what the census \
                answers when asked what it holds, {"reader": 3, "heads": {"owner/name": "<commit>"}}; without it every \
                repository is read. The repositories whose head the census does not hold are fetched into --cache \
                and read there, as census ingest reads them. They are written into --out as reading-0001.json and so on, \
                each a document of at most --documents repositories that the census stores as one run. The document of one \
                repository larger than 32 MiB is written as pieces, named to be sent before it. Nothing is \
                written when nothing moved. A census that stores another reader's version is not written for: the \
                command fails and says so. With --at owner/name@commit, and no --heads, one repository is read at that \
                commit, a fork's baseline, into a --cache that holds no other reading; its document says it is apart, \
                so the census keeps it beside the repository's head and refuses it when it is not the baseline stated \
                of the repository. One line goes to standard output: how many repositories were read and how \
                many documents were written.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(
                \.cache,
                name: .long(.literal("cache")),
                placeholder: "directory",
                help: .init(abstract: "The directory of clones the repositories are fetched into.")
            )
            Command::Command.Option(
                \.heads,
                name: .long(.literal("heads")),
                placeholder: "file",
                help: .init(abstract: "The fleet's pushed heads and descriptions, as rule codes sweep heads writes them.")
            )
            Command::Command.Option(
                \.held,
                name: .long(.literal("held")),
                placeholder: "file",
                help: .init(abstract: "What the census holds, as it answers; every repository is read without it.")
            )
            Command::Command.Option(
                \.at,
                name: .long(.literal("at")),
                placeholder: "owner/name@commit",
                help: .init(abstract: "Read this repository alone, at this whole commit id, in place of --heads.")
            )
            Command::Command.Option(
                \.out,
                name: .long(.literal("out")),
                placeholder: "directory",
                help: .init(abstract: "Where the documents are written.")
            )
            Command::Command.Option(
                \.documents,
                name: .long(.literal("documents")),
                placeholder: "count",
                help: .init(abstract: "The most repositories one document holds.")
            )
            Command::Command.Option(
                \.remote,
                name: .long(.literal("remote")),
                placeholder: "prefix",
                help: .init(abstract: "What a remote is spelled with before owner/name.git.")
            )
            Command::Command.Option(
                \.scratch,
                name: .long(.literal("scratch")),
                placeholder: "directory",
                help: .init(abstract: "Where manifests are evaluated; a directory under TMPDIR unless given.")
            )
            Command::Command.Option(
                \.jobs,
                name: .long(.literal("jobs")),
                placeholder: "count",
                help: .init(abstract: "How many repositories are fetched, manifests evaluated and files parsed at once.")
            )
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard !cache.isEmpty, heads.isEmpty != at.isEmpty, !out.isEmpty else {
            throw .validationFailed(reason: "read needs --cache, --out and either --heads or --at")
        }
        guard at.isEmpty || held.isEmpty else { throw .validationFailed(reason: "--at takes no --held") }
        guard at.isEmpty || Self.named(at) != nil else { throw .validationFailed(reason: "--at \(at) is no owner/name@commit with a whole commit id") }
        guard documents > 0 else { throw .validationFailed(reason: "--documents is at least 1") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            Census.Server.CLI.quiet()
            let now = Census.Server.Clock.now()
            let clones = try Census.Server.CLI.directory(cache, option: "--cache", creating: true)
            let written = try Census.Server.CLI.directory(out, option: "--out", creating: true)
            if let named = Self.named(at) {
                let reading = try await Census.Server.Source.commit(Census.Reader.Cache(directory: clones, remote: remote), named.repository, named.commit).reading(
                    name: "\(now.seconds)",
                    at: now,
                    scratch: scratch.isEmpty ? Census.Server.CLI.scratch(at: now.seconds) : scratch,
                    fanout: .init(jobs: Cardinal(UInt(clamping: jobs))),
                    progress: Census.Server.CLI.say
                )
                try await Self.write(reading, holding: documents, into: written)
                return
            }
            let pushed = try await Self.pushed(heads)
            let holding = try await Self.holding(held)
            guard holding.reader == Census.Revision.Facts.version else {
                throw .configuration(
                    "the census stores reader version \(holding.reader.underlying) and this reader is version \(Census.Revision.Facts.version.underlying): release the census's server first"
                )
            }
            let moved = Census.Refresh.Held.moved(among: pushed.heads, beyond: holding)
            guard !moved.isEmpty else {
                Census.Server.CLI.say("nothing moved: the census holds all \(pushed.heads.count) repositories at their pushed heads")
                print(JSON.object([("repositories", .number(0)), ("documents", .number(0))]).serialize())
                return
            }
            Census.Server.CLI.say("\(moved.count) of \(pushed.heads.count) repositories moved")
            let roster: Census.Reader.Roster
            do throws(Census.Reader.Error) {
                roster = try Census.Reader.Roster(names: moved.map(\.underlying))
            } catch {
                throw .reader(error)
            }
            var descriptions: [Swift.String: Swift.String] = [:]
            for (repository, description) in pushed.descriptions {
                descriptions[repository.underlying.lowercased()] = description
            }
            var reading = try await Census.Server.Source.heads(Census.Reader.Cache(directory: clones, remote: remote), roster).reading(
                name: "\(now.seconds)",
                at: now,
                scratch: scratch.isEmpty ? Census.Server.CLI.scratch(at: now.seconds) : scratch,
                fanout: .init(jobs: Cardinal(UInt(clamping: jobs))),
                progress: Census.Server.CLI.say
            )
            for index in reading.revisions.indices {
                reading.revisions[index].description = descriptions[reading.revisions[index].revision.repository.id.underlying.lowercased()]
            }
            let read = Swift.Set(reading.revisions.map { $0.revision.repository.id.underlying.lowercased() })
            let unread = moved.filter { !read.contains($0.underlying.lowercased()) }
            if !unread.isEmpty {
                Census.Server.CLI.say("moved and not in the reading: \(unread.map(\.underlying).joined(separator: ", "))")
            }
            try await Self.write(reading, holding: documents, into: written)
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Read {
    /// The repository and the whole commit id `text` names as owner/name@commit; nil when it names none.
    static func named(_ text: Swift.String) -> (repository: GitHub.API.Repository.Slug, commit: Git.Object.ID)? {
        let parts = text.split(separator: "@", omittingEmptySubsequences: false).map(Swift.String.init)
        guard parts.count == 2, let repository = GitHub.API.Repository.Slug(parts[0]), let commit = Git.Object.ID(rawValue: parts[1]) else { return nil }
        return (repository, commit)
    }

    /// Writes the documents of `reading`, each of at most `count` repositories, and says how many there are.
    static func write(_ reading: Census.Run.Reading, holding count: Swift.Int, into directory: File.Path) async throws(Census.Server.Error) {
        let dirty = reading.revisions.filter(\.revision.dirty).map(\.revision.repository.id)
        guard dirty.isEmpty else { throw .dirty(dirty) }
        let parts = Census.Run.Reading.parts(of: reading, holding: Cardinal(Swift.UInt(count)))
        var written = 0
        func padded(_ number: Swift.Int, to width: Swift.Int) -> Swift.String {
            let text = Swift.String(number)
            return Swift.String(repeating: "0", count: Swift.max(0, width - text.count)) + text
        }
        for (offset, part) in parts.enumerated() {
            for document in Census.Inventory.Document.documents(of: .init(part)) {
                // A piece's name sorts before the name of the rest, so post sends it first.
                var name = "reading-" + padded(offset + 1, to: 4)
                if case .piece(let number) = document.cut { name += "-" + padded(number, to: 4) }
                try await Self.write([Swift.UInt8](bitPatterns: Census.Inventory.Document.bytes(of: document)), to: "\(directory.string)/\(name).json")
                written += 1
            }
        }
        print(JSON.object([("repositories", .number(reading.revisions.count)), ("documents", .number(written))]).serialize())
    }

    static func pushed(
        _ heads: Swift.String
    ) async throws(Census.Server.Error) -> (heads: [Census.Repository.ID: Swift.String], descriptions: [Census.Repository.ID: Swift.String]) {
        guard let pushed = Census.Refresh.Held.pushed(parsing: try await Self.bytes(of: heads, option: "--heads")) else {
            throw .configuration("--heads \(heads) is not the heads rule codes sweep heads writes")
        }
        return pushed
    }

    static func holding(_ held: Swift.String) async throws(Census.Server.Error) -> Census.Refresh.Held {
        guard !held.isEmpty else { return .init(reader: Census.Revision.Facts.version, heads: [:]) }
        guard let stated = Census.Refresh.Held(parsing: try await Self.bytes(of: held, option: "--held")) else {
            throw .configuration("--held \(held) is not what a census answers")
        }
        return stated
    }

    static func bytes(of text: Swift.String, option: Swift.String) async throws(Census.Server.Error) -> [Swift.UInt8] {
        let path = try Census.Server.CLI.path(text, option: option)
        do throws(Either<Thread.Pool.Error, File.System.Read.Full.Error>) {
            return try await Thread.Pool.shared.run { () throws(File.System.Read.Full.Error) in
                try File(path).read.bytes().map(\.bitPattern)
            }
        } catch {
            throw .configuration("cannot read \(option) \(text): \(error)")
        }
    }

    /// Writes the file at once, in a folder made when it is missing.
    static func write(_ bytes: [Swift.UInt8], to text: Swift.String) async throws(Census.Server.Error) {
        if let slash = text.lastIndex(of: "/"), slash != text.startIndex {
            _ = try Census.Server.CLI.directory(Swift.String(text[..<slash]), option: "a folder", creating: true)
        }
        let path: File.Path
        do throws(File.Path.Error) {
            path = try File.Path(text)
        } catch {
            throw .configuration("\(text) is not a path: \(error)")
        }
        do throws(Either<Thread.Pool.Error, File.System.Write.Atomic.Error>) {
            try await Thread.Pool.shared.run { () throws(File.System.Write.Atomic.Error) in
                try File(path).write.atomic(contentsOf: bytes.lazy.map { Byte(bitPattern: $0) })
            }
        } catch {
            throw .configuration("cannot write \(text): \(error)")
        }
    }
}
