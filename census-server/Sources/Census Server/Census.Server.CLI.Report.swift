public import Census
import Census_Inventory
public import Command
import Git
public import JSON
import Tagged
import Time

extension Census.Server.CLI {
    public struct Report: Swift.Sendable, Command::Command.`Protocol` {
        public var kind: Swift.String
        public var repository: Swift.String
        public var run: Swift.String
        public var platform: Swift.String
        public var out: Swift.String
        public var checkout: Swift.String
        public var lines: Swift.String
        public var memory: Swift.Int?
        public var atOnce: Swift.Int?

        public init(
            kind: Swift.String = "",
            repository: Swift.String = "",
            run: Swift.String = "",
            platform: Swift.String = "",
            out: Swift.String = "",
            checkout: Swift.String = "",
            lines: Swift.String = "",
            memory: Swift.Int? = nil,
            atOnce: Swift.Int? = nil
        ) {
            self.kind = kind
            self.repository = repository
            self.run = run
            self.platform = platform
            self.out = out
            self.checkout = checkout
            self.lines = lines
            self.memory = memory
            self.atOnce = atOnce
        }
    }
}

extension Census.Server.CLI.Report {
    public static let kinds = ["coverage", "conformances", "unused", "tests", "growth", "requests"]

    public static var configuration: Command::Command.Configuration {
        .init(
            name: "report",
            abstract: "Write the record of a rule codes coverage, conformances, unused, growth or test --required run, or of the requests of a server, from its --json lines.",
            discussion: """
                Reads the lines that rule codes coverage, rule codes conformances, rule codes unused, rule codes growth or, for tests, \
                rule codes test --required printed with \
                --json in the checkout, one JSON object each and the package's line last, and writes one record for \
                census post --kind of the same name: the repository, the head of the checkout, the platform, the run, \
                the time it started, and the lines as they were printed. A line that is no JSON object is left out. \
                For requests, the lines are those a server's request measurement wrote (one growth or unmeasured line \
                per request), and --memory and --at-once say what its instance leaves free, in bytes, and how many \
                requests can run at once: census divides the one by the other into the budget of a request. \
                The record goes to --out, else to standard output; one line goes to standard error: how many lines it \
                holds.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(\.kind, name: .long(.literal("kind")), placeholder: "coverage|conformances|unused|tests|growth|requests", help: .init(abstract: "The command that printed the lines."))
            Command::Command.Option(\.repository, name: .long(.literal("repository")), placeholder: "owner/name", help: .init(abstract: "The repository the checkout is of."))
            Command::Command.Option(\.run, name: .long(.literal("run")), placeholder: "address", help: .init(abstract: "The address of the run that read it."))
            Command::Command.Option(\.platform, name: .long(.literal("platform")), placeholder: "name", help: .init(abstract: "The platform it ran on, such as linux."))
            Command::Command.Option(\.out, name: .long(.literal("out")), placeholder: "file", help: .init(abstract: "Where the record goes; standard output when not given."))
            Command::Command.Option(\.memory, name: .long(.literal("memory")), placeholder: "bytes", help: .init(abstract: "With --kind requests: the memory the server's instance leaves free."))
            Command::Command.Option(\.atOnce, name: .long(.literal("at-once")), placeholder: "number", help: .init(abstract: "With --kind requests: how many requests can run at once."))
            Command::Command.Positional(\.checkout, name: "checkout", placeholder: "directory", help: .init(abstract: "The checkout the command ran in, at the head it states."))
            Command::Command.Positional(\.lines, name: "lines", placeholder: "file", help: .init(abstract: "The --json lines the command printed."))
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard Self.kinds.contains(kind) else { throw .validationFailed(reason: "--kind is coverage, conformances, unused, tests, growth or requests") }
        guard repository.split(separator: "/").count == 2 else { throw .validationFailed(reason: "--repository is owner/name") }
        guard !run.isEmpty else { throw .validationFailed(reason: "report needs --run") }
        guard kind != "requests" || ((memory ?? 0) > 0 && (atOnce ?? 0) > 0) else {
            throw .validationFailed(reason: "--kind requests needs --memory and --at-once, both above zero")
        }
        guard !checkout.isEmpty, !lines.isEmpty else { throw .validationFailed(reason: "report needs a checkout and the file of lines") }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let started = Census.Server.Clock.now()
            let head = try Census.Server.CLI.Interface.head(of: checkout)
            let bytes = try await Census.Server.CLI.Read.bytes(of: lines, option: "the lines")
            let record = Self.record(
                Swift.String(decoding: bytes, as: Swift.UTF8.self),
                repository: repository,
                head: head,
                platform: platform,
                run: run,
                started: Census.Server.CLI.Record.text(started),
                closing: closing
            )
            let held = (record["lines"].array?.count ?? 0) - (closing == nil ? 0 : 1)
            guard held > 0 else { throw .configuration("\(lines) holds no JSON line") }
            let text = record.serialize()
            if out.isEmpty {
                print(text)
            } else {
                try await Census.Server.CLI.Read.write(Swift.Array(text.utf8), to: out)
            }
            Census.Server.CLI.say("\(repository) at \(head): \(kind), \(held) lines")
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Report {
    /// The last line of a record of requests; the other kinds print their own.
    var closing: JSON? {
        guard kind == "requests", let memory, let atOnce else { return nil }
        return .object([("memory", .number(memory)), ("requests at once", .number(atOnce))])
    }

    public static func record(
        _ text: Swift.String,
        repository: Swift.String,
        head: Swift.String,
        platform: Swift.String,
        run: Swift.String,
        started: Swift.String,
        closing: JSON? = nil
    ) -> JSON {
        let lines = text.split(whereSeparator: \.isNewline).compactMap { line -> JSON? in
            do throws(JSON.Error) {
                let json = try JSON.parse(Swift.String(line))
                return json.isObject ? json : nil
            } catch {
                return nil
            }
        }
        return .object([
            ("repository", .string(repository)),
            ("sha", .string(head)),
            ("platform", .string(platform)),
            ("run", .string(run)),
            ("started", .string(started)),
            ("lines", .array(lines + (closing.map { [$0] } ?? []))),
        ])
    }
}
