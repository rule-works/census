import Census
import File_System
import File_System_Test_Support
import Sweep
import Testing

@testable import Census_Server

@Suite struct `Census.Server.CLI.Record Tests` {
    @Test func `a sweep whose results the record would lose fails and writes no record`() async throws {
        try await File.Directory.temporary { scratch in
            let work = "\(scratch.path.string)/work"
            let sweeps = "\(scratch.path.string)/sweeps"
            _ = try Census.Server.CLI.directory(work, option: "--work", creating: true)
            _ = try Census.Server.CLI.directory(sweeps, option: "--sweeps", creating: true)
            let files = [
                "plan.json": #"{"parts": [{"id": "linux-1", "tested": ["alpha"], "members": ["alpha"], "files": 1}]}"#,
                "heads.json": #"[{"owner": "stack", "name": "alpha", "sha": "000000000000000000000000000000000000000a"}]"#,
                "results-linux-1.jsonl":
                    #"{"name": "alpha", "owner": "other", "sha": "000000000000000000000000000000000000000a", "state": "green", "detail": "", "part": "linux-1"}"#,
            ]
            for (name, text) in files {
                try await Census.Server.CLI.Read.write(Swift.Array(text.utf8), to: "\(work)/\(name)")
            }
            var record = Census.Server.CLI.Record(
                platform: "linux",
                work: work,
                sweeps: sweeps,
                run: "invented",
                started: "2026-01-02T03:00:00Z"
            )
            await #expect(throws: (any Swift.Error).self) { try await record.run() }
            #expect(Census.Server.CLI.Record.names(in: "\(sweeps)/records/linux").isEmpty)
            #expect(Census.Server.CLI.Record.names(in: "\(sweeps)/state").isEmpty)
        }
    }

    @Test func `a probe of two repositories with the same detail records`() async throws {
        try await File.Directory.temporary { scratch in
            let work = "\(scratch.path.string)/work"
            let sweeps = "\(scratch.path.string)/sweeps"
            _ = try Census.Server.CLI.directory(work, option: "--work", creating: true)
            let files = [
                "plan.json": #"{"parts": [{"id": "linux-1", "tested": ["alpha", "beta"], "members": ["alpha", "beta"], "files": 2}]}"#,
                "heads.json":
                    #"[{"owner": "stack", "name": "alpha", "sha": "000000000000000000000000000000000000000a"}, {"owner": "stack", "name": "beta", "sha": "000000000000000000000000000000000000000b"}]"#,
                "results-linux-1.jsonl": """
                {"name": "alpha", "owner": "stack", "sha": "000000000000000000000000000000000000000a", "state": "green", "detail": "its tests pass", "part": "linux-1"}
                {"name": "beta", "owner": "stack", "sha": "000000000000000000000000000000000000000b", "state": "green", "detail": "its tests pass", "part": "linux-1"}
                """,
            ]
            for (name, text) in files {
                try await Census.Server.CLI.Read.write(Swift.Array(text.utf8), to: "\(work)/\(name)")
            }
            var record = Census.Server.CLI.Record(platform: "linux", work: work, sweeps: sweeps, run: "invented", started: "2026-01-02T03:00:00Z", probe: true)
            try await record.run()
            #expect(Census.Server.CLI.Record.names(in: "\(sweeps)/records/linux-probe").count == 1)
        }
    }

    @Test func `checks run again are posted as the platform's and change no state`() async throws {
        try await File.Directory.temporary { scratch in
            let work = "\(scratch.path.string)/work"
            let sweeps = "\(scratch.path.string)/sweeps"
            _ = try Census.Server.CLI.directory(work, option: "--work", creating: true)
            let files = [
                "plan.json": #"{"parts": [{"id": "linux-release-1", "tested": ["alpha"], "members": ["alpha"], "files": 1}]}"#,
                "heads.json": #"[{"owner": "stack", "name": "alpha", "sha": "000000000000000000000000000000000000000a"}]"#,
                "results-linux-release-1.jsonl":
                    #"{"name": "alpha", "owner": "stack", "sha": "000000000000000000000000000000000000000a", "state": "green", "detail": "its tests pass", "part": "linux-release-1"}"#,
            ]
            for (name, text) in files {
                try await Census.Server.CLI.Read.write(Swift.Array(text.utf8), to: "\(work)/\(name)")
            }
            var record = Census.Server.CLI.Record(platform: "linux-release", work: work, sweeps: sweeps, run: "invented", started: "2026-01-02T03:00:00Z", again: true)
            try await record.run()
            #expect(Census.Server.CLI.Record.names(in: "\(sweeps)/records/linux-release").count == 1)
            #expect(Census.Server.CLI.Record.names(in: "\(work)/post/records/linux-release").count == 1)
            #expect(Census.Server.CLI.Record.names(in: "\(sweeps)/state").isEmpty)
            #expect(Census.Server.CLI.Record.names(in: "\(sweeps)/whole").isEmpty)
        }
    }

    @Test func `a record that lacks one repository's result does not match, though another holds the same detail`() {
        let alpha = Sweep::Sweep.Result(name: "alpha", owner: "stack", state: .green, detail: "its tests pass", part: "linux-1")
        let beta = Sweep::Sweep.Result(name: "beta", owner: "stack", state: .green, detail: "its tests pass", part: "linux-1")
        #expect(Census.Server.CLI.Record.unmatched([alpha, beta], in: [alpha]) == "its tests pass")
    }

    @Test func `a missing checkout of the branch sweeps is made`() async throws {
        try await File.Directory.temporary { scratch in
            let work = "\(scratch.path.string)/work"
            let sweeps = "\(scratch.path.string)/probe-sweeps"
            _ = try Census.Server.CLI.directory(work, option: "--work", creating: true)
            var record = Census.Server.CLI.Record(platform: "linux", work: work, sweeps: sweeps, run: "invented", started: "2026-01-02T03:00:00Z")
            _ = try? await record.run()
            #expect(File.System.Stat.exists(at: try File.Path(sweeps)))
        }
    }

    @Test func `a whole sweep marks its start and keeps the lint id from its work`() async throws {
        try await File.Directory.temporary { scratch in
            let work = "\(scratch.path.string)/work"
            let sweeps = "\(scratch.path.string)/sweeps"
            _ = try Census.Server.CLI.directory(work, option: "--work", creating: true)
            let files = [
                "plan.json": #"{"parts": [{"id": "linux-1", "tested": ["alpha"], "members": ["alpha"], "files": 1}]}"#,
                "heads.json": #"[{"owner": "rule-codes", "name": "alpha", "sha": "000000000000000000000000000000000000000a"}]"#,
                "results-linux-1.jsonl":
                    #"{"name": "alpha", "owner": "rule-codes", "sha": "000000000000000000000000000000000000000a", "state": "green", "detail": "", "part": "linux-1", "toolchain": "t"}"#,
                "lint-1.jsonl": #"{"name": "alpha", "owner": "rule-codes", "sha": "000000000000000000000000000000000000000a", "measured": false, "detail": "not fetched"}"#,
                "lintid": "lint-7\n",
            ]
            for (name, text) in files {
                try await Census.Server.CLI.Read.write(Swift.Array(text.utf8), to: "\(work)/\(name)")
            }
            var record = Census.Server.CLI.Record(platform: "linux", work: work, sweeps: sweeps, run: "invented", started: "2026-01-02T03:00:00Z")
            try await record.run()
            let whole = try await Census.Server.CLI.Read.bytes(of: "\(sweeps)/whole/linux", option: "--sweeps")
            #expect(Swift.String(decoding: whole, as: Swift.UTF8.self) == "2026-01-02T03:00:00Z\n")
            let state = try await Census.Server.CLI.Read.bytes(of: "\(sweeps)/state/linux.json", option: "--sweeps")
            #expect(Swift.String(decoding: state, as: Swift.UTF8.self).contains("lint-7"))
        }
    }
}
