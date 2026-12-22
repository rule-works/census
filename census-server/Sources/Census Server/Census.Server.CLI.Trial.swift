import Async_Fanout
public import Census
import Census_Reader
public import Command
import File_System
import JSON
import Path
import Tagged
import Time

extension Census.Server.CLI {
    /// `census trial`: `general body` over the libraries of a directory of checkouts, stored nowhere.
    public struct Trial: Swift.Sendable, Command::Command.`Protocol` {
        public var root: Swift.String
        public var classes: Swift.String
        public var out: Swift.String
        public var scratch: Swift.String
        public var jobs: Swift.Int

        public init(root: Swift.String = "", classes: Swift.String = "", out: Swift.String = "", scratch: Swift.String = "", jobs: Swift.Int = 4) {
            self.root = root
            self.classes = classes
            self.out = out
            self.scratch = scratch
            self.jobs = jobs
        }
    }
}

extension Census.Server.CLI.Trial {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "trial",
            abstract: "Run general body over the libraries of a directory of checkouts, as a trial.",
            discussion: """
                The checkouts under --root are read as ingest --root reads them, and general body is asked of every \
                repository that --classes, lines of owner/name and class, states as a library. --out gets one JSON \
                line per finding: the declaration, the packages its signature and body name, the lowest package that \
                takes all of them, and the kinds it is of. One JSON object goes to standard output: the count per \
                class, per repository and per kind. Nothing is stored, and no finding is one of the fleet.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(
                \.root,
                name: .long(.literal("root")),
                placeholder: "directory",
                help: .init(abstract: "The directory of checkouts, as owner/name.")
            )
            Command::Command.Option(
                \.classes,
                name: .long(.literal("classes")),
                placeholder: "file",
                help: .init(abstract: "Lines of owner/name and class.")
            )
            Command::Command.Option(
                \.out,
                name: .long(.literal("out")),
                placeholder: "file",
                help: .init(abstract: "Where the findings are written, one JSON line each.")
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
                help: .init(abstract: "How many manifests are evaluated and files parsed at once.")
            )
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard !root.isEmpty, !classes.isEmpty, !out.isEmpty else {
            throw .validationFailed(reason: "trial needs --root, --classes and --out")
        }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            Census.Server.CLI.quiet()
            let now = Census.Server.Clock.now()
            let directory = try Census.Server.CLI.directory(root, option: "--root")
            let stated = Self.classes(
                parsing: Swift.String(decoding: try await Census.Server.CLI.Read.bytes(of: classes, option: "--classes"), as: Swift.UTF8.self)
            )
            let reading = try await Census.Server.Source.checkouts(root: directory, excluded: []).reading(
                name: "\(now.seconds)",
                at: now,
                scratch: scratch.isEmpty ? Census.Server.CLI.scratch(at: now.seconds) : scratch,
                fanout: .init(jobs: Cardinal(UInt(clamping: jobs))),
                progress: Census.Server.CLI.say
            )
            var findings = [Census.Body.Trial](trial: reading, classes: stated)
            try await Self.declarations(&findings, under: directory.string)

            var lines: [Swift.UInt8] = []
            for finding in findings {
                lines += Swift.Array(Self.json(finding).serialize().utf8)
                lines.append(0x0A)
            }
            try await Census.Server.CLI.Read.write(lines, to: out)
            print(Self.counts(findings, reading: reading, classes: stated).serialize())
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Trial {
    static func classes(parsing text: Swift.String) -> [Census.Repository.ID: Census.Repository.Class] {
        var classes: [Census.Repository.ID: Census.Repository.Class] = [:]
        for line in text.split(separator: "\n") {
            let words = line.split(separator: " ")
            guard words.count == 2, let stated = Census.Repository.Class(Swift.String(words[1])) else { continue }
            classes[.init(Swift.String(words[0]))] = stated
        }
        return classes
    }

    /// Marks each finding whose body, read from its source, is only a declaration.
    static func declarations(_ findings: inout [Census.Body.Trial], under root: Swift.String) async throws(Census.Server.Error) {
        var declared: [Swift.String: Swift.Set<Census.Reader.Declared>] = [:]
        for index in findings.indices {
            let finding = findings[index]
            let package = finding.package.underlying
            let file = root + (package == "." ? "" : "/" + package) + "/" + finding.file.string
            if declared[file] == nil {
                let source = Swift.String(decoding: try await Census.Server.CLI.Read.bytes(of: file, option: "a source"), as: Swift.UTF8.self)
                declared[file] = Census.Reader.Declared.all(in: source)
            }
            if declared[file]?.contains(.init(line: finding.line, name: finding.member)) == true {
                findings[index].kinds.insert(.declaration)
            }
        }
    }

    static func json(_ finding: Census.Body.Trial) -> JSON {
        let declaration = finding.owner.components.isEmpty ? finding.member : "\(finding.owner).\(finding.member)"
        return .object([
            ("repository", .string(finding.repository.underlying)),
            ("class", .string(finding.class.rawValue)),
            ("package", .string(finding.package.underlying)),
            ("target", .string(finding.target.underlying)),
            ("declaration", .string(declaration)),
            ("file", .string(finding.file.string)),
            ("line", .number(Swift.Int(finding.line))),
            ("names", .array(finding.named.map { .string($0.underlying) })),
            ("lowest", .string(finding.lowest?.underlying ?? (finding.named.isEmpty ? "the standard library only" : "no package takes them all"))),
            ("outside", .array(finding.outside.map { .string($0) })),
            ("kinds", .array(finding.kinds.sorted().map { .string($0.rawValue) })),
        ])
    }

    static func counts(
        _ findings: [Census.Body.Trial],
        reading: Census.Run.Reading,
        classes: [Census.Repository.ID: Census.Repository.Class]
    ) -> JSON {
        var perClass: [Swift.String: Swift.Int] = [:]
        var perRepository: [Swift.String: Swift.Int] = [:]
        var perKind: [Swift.String: Swift.Int] = [:]
        var unkinded = 0
        for finding in findings {
            perClass[finding.class.rawValue, default: 0] += 1
            perRepository[finding.repository.underlying, default: 0] += 1
            for kind in finding.kinds { perKind[kind.rawValue, default: 0] += 1 }
            if finding.kinds.isEmpty { unkinded += 1 }
        }
        let libraries = reading.revisions.filter { facts in
            classes[facts.revision.repository.id].map(Census.Repository.Class.libraries.contains) ?? false
        }
        let failed = libraries.flatMap(\.failures).map(\.package.underlying).sorted()
        func object(_ counts: [Swift.String: Swift.Int]) -> JSON {
            .object(counts.sorted { $0.key < $1.key }.map { ($0.key, .number($0.value)) })
        }
        return .object([
            ("reader", .number(Census.Revision.Facts.version.underlying)),
            ("libraries read", .number(libraries.count)),
            ("unread manifests", .array(failed.map { .string($0) })),
            ("findings", .number(findings.count)),
            ("of no kind", .number(unkinded)),
            ("classes", object(perClass)),
            ("kinds", object(perKind)),
            ("repositories", object(perRepository)),
        ])
    }
}
