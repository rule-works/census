import Byte
import Calendar_Gregorian
public import Census
import Census_Inventory
public import Command
import Environment
import File_System
import GitHub_API
import HTTP_Client
import HTTP_Client_Network
import IETF_RFC_3339
import JSON
import Kernel
import Operation
import Operation_Walk
import Path
import Product_Macro
import Sweep
import Tagged
import Thread
import Time

extension Census.Server.CLI {
    @Memberwise
    public struct Record: Swift.Sendable, Command::Command.`Protocol` {
        public var platform: Swift.String = ""
        public var work: Swift.String = ""
        public var sweeps: Swift.String = ""
        public var run: Swift.String = ""
        public var started: Swift.String = ""
        public var rule: Swift.String = ""
        public var lintID: Swift.String = ""
        public var probe: Swift.Bool = false
        public var again: Swift.Bool = false
        public var baseline: Swift.Bool = false
        public var narrow: Swift.Bool = false
        public var partial: Swift.Bool = false
    }
}

extension Census.Server.CLI.Record {
    public static var configuration: Command::Command.Configuration {
        .init(
            name: "record",
            abstract: "Write the record of a sweep and its platform's state from what the sweep's jobs left behind.",
            discussion: """
                --work holds plan.json and heads.json, and what each part wrote: results-*.jsonl, timing-*.json and \
                toolchain-*.json, lint-*.jsonl from the lint, and allocations-*.jsonl, validate-*.jsonl, hops-*.jsonl, \
                hidden-*.jsonl, readme-*.jsonl, interface-*.jsonl, coverage-*.jsonl, conformances-*.jsonl, laws-*.jsonl and settings-*.jsonl from the \
                checks, one line per repository, and expectations-*.jsonl, one line of `rule codes sweep expectations` \
                per loosened test expectation, with the repository as name, and measures-*.jsonl, one line per repository with \
                its owner, name, sha and measures: each a suite, a metric (wall or cpu in nanoseconds, compile in milliseconds, allocations, or \
                score in millionths of the full score) and a whole value. --sweeps is a checkout of the branch sweeps, made when it is missing. The \
                record is written to records/<platform>/<time>-<run>.json there, under <platform>-probe for --probe and <platform>-baseline for --baseline, without \
                the sites of the lint findings; the body to post, the same record with the sites, is written to \
                post/records/<platform>/<time>-<run>.json under --work. The file \
                state/<platform>.json takes the sweep's heads, its green repositories and what it linted; a baseline changes \
                no state, --again (checks run again for some repositories) is posted as the platform's and changes no state, and a probe changes none and fails unless the record holds each of its results as rule wrote it, with its owner; a --partial sweep keeps the heads of the last whole one. --run is the address of the \
                workflow run, whose jobs and their times are read from GitHub with GH_TOKEN; without a token the record \
                holds no jobs. The record says its scope (probe; baseline; again; narrow for --narrow, a sweep after a push of the \
                moved repositories and their dependents; or whole) and the repositories it tested. A whole sweep writes \
                its start to whole/<platform> there, so the sweeps after a push are narrow until the night's hour \
                passes again. One line goes to \
                standard output: the record's path, the path of the body to post, and its counts by state. When \
                GITHUB_STEP_SUMMARY names a file, a table of the counts and the red repositories is added to it.
                """
        )
    }

    public static var schema: Command::Command.Schema.Definition<Self> {
        .init {
            Command::Command.Option(\.platform, name: .long(.literal("platform")), placeholder: "name", help: .init(abstract: "The record's platform, such as linux or windows."))
            Command::Command.Option(\.work, name: .long(.literal("work")), placeholder: "directory", help: .init(abstract: "What the sweep's jobs left behind."))
            Command::Command.Option(\.sweeps, name: .long(.literal("sweeps")), placeholder: "directory", help: .init(abstract: "A checkout of the branch sweeps."))
            Command::Command.Option(\.run, name: .long(.literal("run")), placeholder: "address", help: .init(abstract: "The address of the workflow run."))
            Command::Command.Option(\.started, name: .long(.literal("started")), placeholder: "time", help: .init(abstract: "When the sweep started, in RFC 3339."))
            Command::Command.Option(\.rule, name: .long(.literal("rule")), placeholder: "commit", help: .init(abstract: "The commit of rule the sweep ran."))
            Command::Command.Option(
                \.lintID,
                name: .long(.literal("lint-id")),
                placeholder: "id",
                help: .init(
                    abstract:
                        "The id of rule's lint rules (rule codes sweep lint-id): the state keeps it as what each lint read, in place of the commit. Empty: the file lintid in --work, when it is there."
                )
            )
            Command::Command.Flag(\.probe, name: .long(.literal("probe")), help: .init(abstract: "The sweep tested some repositories only."))
            Command::Command.Flag(\.again, name: .long(.literal("again")), help: .init(abstract: "The sweep ran checks again for some repositories: census post sends the record, and no state changes."))
            Command::Command.Flag(\.baseline, name: .long(.literal("baseline")), help: .init(abstract: "The sweep tested forks at their baselines: census post sends the record, and no state changes."))
            Command::Command.Flag(\.narrow, name: .long(.literal("narrow")), help: .init(abstract: "The sweep tested the moved repositories and their dependents only."))
            Command::Command.Flag(\.partial, name: .long(.literal("partial")), help: .init(abstract: "A part was cancelled or got no runner."))
        }
    }

    public mutating func validate() throws(Command::Command.Error) {
        guard !platform.isEmpty, !work.isEmpty, !sweeps.isEmpty, !run.isEmpty, !started.isEmpty else {
            throw .validationFailed(reason: "record needs --platform, --work, --sweeps, --run and --started")
        }
    }

    public mutating func run() async throws(Command::Command.Error) {
        do throws(Census.Server.Error) {
            let now = Census.Server.Clock.now()
            let directory = try Census.Server.CLI.directory(work, option: "--work")
            let branch = try Census.Server.CLI.directory(sweeps, option: "--sweeps", creating: true)
            let names = Census.Server.CLI.Record.names(in: directory.string)
            func object(_ name: Swift.String) async throws(Census.Server.Error) -> JSON {
                try Self.json(try await Census.Server.CLI.Read.bytes(of: "\(directory.string)/\(name)", option: "--work"), file: name)
            }
            func each(_ prefix: Swift.String, _ suffix: Swift.String) async throws(Census.Server.Error) -> [JSON] {
                var values: [JSON] = []
                for name in names where name.hasPrefix(prefix) && name.hasSuffix(suffix) {
                    let bytes = try await Census.Server.CLI.Read.bytes(of: "\(directory.string)/\(name)", option: "--work")
                    for line in bytes.split(separator: 0x0A) where !line.allSatisfy({ $0 == 0x20 || $0 == 0x09 || $0 == 0x0D }) {
                        values.append(try Self.json(Swift.Array(line), file: name))
                    }
                }
                return values
            }
            func lines<Line: JSON.Coded>(_ prefix: Swift.String, _ suffix: Swift.String = ".jsonl") async throws(Census.Server.Error) -> [Line] {
                var lines: [Line] = []
                for line in try await each(prefix, suffix) {
                    do throws(JSON.Error) { lines.append(try Line(json: line)) } catch { throw .configuration("a line of \(prefix)*\(suffix) in --work is refused: \(error)") }
                }
                return lines
            }
            let finished = try Self.text(now)
            let sweep = Census.Sweep.Work(
                platform: platform,
                probe: probe,
                baseline: baseline,
                again: again,
                narrow: narrow,
                partial: partial,
                run: run,
                started: started,
                finished: finished,
                rule: rule,
                lintID: lintID.isEmpty && names.contains("lintid") ? try await Self.word(in: "\(directory.string)/lintid") : lintID,
                plan: try await object("plan.json"),
                heads: try await object("heads.json").array ?? [],
                results: try await lines("results-"),
                timings: try await lines("timing-", ".json"),
                toolchains: try await lines("toolchain-", ".json"),
                jobs: await Self.jobs(of: run),
                lint: try await lines("lint-"),
                allocations: try await lines("allocations-"),
                validate: try await lines("validate-"),
                hops: try await lines("hops-"),
                hidden: try await lines("hidden-"),
                readme: try await lines("readme-"),
                interface: try await lines("interface-"),
                coverage: try await lines("coverage-"),
                conformances: try await lines("conformances-"),
                laws: try await lines("laws-"),
                settings: try await lines("settings-"),
                expectations: try await lines("expectations-"),
                measures: try await lines("measures-")
            )
            let lost = sweep.lost
            guard lost.isEmpty else {
                let names = lost.prefix(10).map { "\($0.owner)/\($0.name)" }.joined(separator: ", ")
                throw .configuration("\(lost.count) results match no tested repository of the plan, so the record would lose them: \(names)")
            }
            let name = "records/\(sweep.kind)/\(try Self.stamp(now))-\(run.split(separator: "/").last.map(Swift.String.init) ?? "run").json"
            let file: Path
            do throws(Path.Error) {
                file = try Path(validating: name)
            } catch {
                throw .configuration("the record \(name) is no path: \(error)")
            }
            let record = JSON(record: sweep.kept)
            let posted = JSON(record: sweep)
            if sweep.probe, let missing = Self.unmatched(sweep.results, in: sweep.outcomes) {
                throw .configuration("the record holds no result of rule with the detail \"\(missing)\": census made its own in its place")
            }
            let statePath = "\(branch.string)/state/\(platform).json"
            let held: JSON
            if Self.names(in: "\(branch.string)/state").contains("\(platform).json") {
                held = try Self.json(try await Census.Server.CLI.Read.bytes(of: statePath, option: "--sweeps"), file: statePath)
            } else {
                held = .object([("heads", .object([])), ("green", .object([]))])
            }
            for folder in ["records/\(sweep.kind)", "state"] {
                _ = try Census.Server.CLI.directory("\(branch.string)/\(folder)", option: "--sweeps", creating: true)
            }
            _ = try Census.Server.CLI.directory("\(directory.string)/post/records/\(sweep.kind)", option: "--work", creating: true)
            try await Census.Server.CLI.Read.write(Swift.Array(record.serialize().utf8), to: "\(branch.string)/\(file.string)")
            let post = "\(directory.string)/post/\(file.string)"
            try await Census.Server.CLI.Read.write(Swift.Array(posted.serialize().utf8), to: post)
            if !sweep.aside {
                try await Census.Server.CLI.Read.write(Swift.Array(JSON(state: held, after: sweep, record: file).serialize().utf8), to: statePath)
            }
            if !sweep.aside, !sweep.narrow {
                _ = try Census.Server.CLI.directory("\(branch.string)/whole", option: "--sweeps", creating: true)
                try await Census.Server.CLI.Read.write(Swift.Array("\(started)\n".utf8), to: "\(branch.string)/whole/\(platform)")
            }
            try await Self.summarize(record)
            print(JSON.object([("record", .string(file.string)), ("post", .string(post)), ("counts", record["counts"])]).serialize())
        } catch {
            throw Census.Server.CLI.failure(error)
        }
    }
}

extension Census.Server.CLI.Record {
    static func names(in path: Swift.String) -> [Swift.String] {
        guard let directory = try? File.Path(path) else { return [] }
        guard let entries = try? File.Directory.Contents.list(at: File.Directory(directory)) else { return [] }
        return entries.filter { $0.type == .file }.map { Swift.String(lossy: $0.name) }.sorted()
    }

    static func word(in file: Swift.String) async throws(Census.Server.Error) -> Swift.String {
        let bytes = try await Census.Server.CLI.Read.bytes(of: file, option: "--work")
        return Swift.String(decoding: bytes.filter { $0 != 0x20 && $0 != 0x09 && $0 != 0x0A && $0 != 0x0D }, as: Swift.UTF8.self)
    }

    static func json(_ bytes: [Swift.UInt8], file: Swift.String) throws(Census.Server.Error) -> JSON {
        do throws(JSON.Error) {
            return try JSON.parse(bytes.map { Byte($0) })
        } catch {
            throw .configuration("\(file) is no JSON: \(error)")
        }
    }

    static func unmatched(_ results: [Sweep::Sweep.Result], in recorded: [Sweep::Sweep.Result]) -> Swift.String? {
        results.first { result in
            recorded.count { $0.name == result.name && $0.detail == result.detail && !$0.owner.isEmpty && $0.owner == result.owner } != 1
        }?.detail
    }

    static func stamp(_ instant: Time.Instant) throws(Census.Server.Error) -> Swift.String {
        try Self.text(instant).filter { $0 != ":" }
    }

    static func text(_ instant: Time.Instant) throws(Census.Server.Error) -> Swift.String {
        do throws(IETF.RFC.`3339`.DateTime.Error) {
            return try IETF.RFC.`3339`.DateTime(instant).description
        } catch {
            throw .configuration("an instant of the sweep has no RFC 3339 text: \(error)")
        }
    }

    static func jobs(of address: Swift.String) async -> [GitHub.API.Workflow.Run.Job] {
        let parts = address.split(separator: "/")
        guard
            parts.count >= 6, parts[parts.count - 2] == "runs",
            let id = Swift.UInt64(parts[parts.count - 1]),
            let repository = GitHub.API.Repository.Slug("\(parts[parts.count - 5])/\(parts[parts.count - 4])")
        else {
            Census.Server.CLI.say("::warning::\(address) is no workflow run: the record holds no jobs")
            return []
        }
        guard let token = Environment.read("GH_TOKEN"), !token.isEmpty else {
            Census.Server.CLI.say("::warning::GH_TOKEN is not set: the record holds no jobs")
            return []
        }
        guard let limit = Operation.Walk.Limit(pages: 10, items: 1_000) else { return [] }
        do {
            let github = try Census.Server.Token(token).api(over: .network(limit: 33_554_432, timeout: .seconds(60)))
            return try await GitHub.API.Workflows.Jobs.walk(on: github.workflows, from: .init(repository: repository, run: .init(id)), limit: limit)
        } catch {
            Census.Server.CLI.say("::warning::the run's jobs could not be read: \(error)")
            return []
        }
    }

    static func summarize(_ record: JSON) async throws(Census.Server.Error) {
        guard let path = Environment.read("GITHUB_STEP_SUMMARY"), !path.isEmpty else { return }
        var lines = ["### \(Swift.String(record["platform"])) sweep", "", "| State | Repositories |", "|---|---|"]
        for (state, count) in record["counts"].object ?? [] { lines.append("| \(state) | \(Swift.Int(count) ?? 0) |") }
        lines += ["", "Red:"]
        for result in record["results"].array ?? [] where Swift.String(result["state"]) == "red" {
            lines.append("- `\(Swift.String(result["name"]))`: \(Swift.String(Swift.String(result["detail"]).prefix(300)))")
        }
        let held = (try? await Census.Server.CLI.Read.bytes(of: path, option: "GITHUB_STEP_SUMMARY")) ?? []
        try await Census.Server.CLI.Read.write(held + Swift.Array((lines.joined(separator: "\n") + "\n").utf8), to: path)
    }
}
