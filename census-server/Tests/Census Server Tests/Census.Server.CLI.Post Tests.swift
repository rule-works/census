import Byte
import Census
import File_System
import GitHub_API
import GitHub_API_Identity
import HTTP
import HTTP_Client
import IETF_RFC_9110
import JSON
import Sweep
import Synchronization
import Testing

@testable import Census_Server

@Suite(.timeLimit(.minutes(1))) struct `Census.Server.CLI.Post Tests` {
    @Test func `a refusal for the secret or the rate and a server's failure are tried again, another refusal is not`() {
        #expect([401, 429, 500, 502, 503, 507].allSatisfy(Census.Server.CLI.Post.retried))
        #expect(![400, 403, 404, 413, 422].contains(where: Census.Server.CLI.Post.retried))
    }

    @Test func `each try goes with a new token for the census's scheme and host`() async throws {
        let tokens = Mutex(0)
        let sent = Mutex<[Swift.String]>([])
        let http = HTTP.Client.answered { request in
            if request.target.reference == "https://example.com/token?audience=https://census.example" {
                let count = tokens.withLock { count in
                    count += 1
                    return count
                }
                return .init(status: .ok, headers: [], content: [Byte](utf8: #"{"value":"t\#(count)"}"#))
            }
            let tries = sent.withLock { sent in
                sent += request.headers[.authorization].map(\.text)
                return sent.count
            }
            return .init(status: tries < 2 ? .unauthorized : .created, headers: [], content: [Byte](utf8: "taken"))
        }
        let answer = try await Census.Server.CLI.Post.send(
            [],
            to: "https://census.example/hooks/census",
            content: "application/json",
            identity: .init(address: "https://example.com/token", bearer: "invented"),
            secret: nil,
            http: http,
            pauses: [0]
        )
        #expect(answer == "taken")
        #expect(sent.withLock { $0 } == ["Bearer t1", "Bearer t2"])
    }

    @Test func `the waits are whole seconds, comma-separated`() {
        #expect(Census.Server.CLI.Post.pauses("30,60, 120") == [30, 60, 120])
        #expect(Census.Server.CLI.Post.pauses("") == [])
        #expect(Census.Server.CLI.Post.pauses("30,soon") == nil)
        #expect(Census.Server.CLI.Post.pauses("-1") == nil)
    }

    @Test func `a sweep record not taken names the glob that posts it again`() {
        let line = Census.Server.CLI.Post.again("work/sweeps/records/linux/2026-12-20-1.json")
        #expect(line.hasSuffix("--field records='linux/2026-12-20-1.json'"))
    }

    @Test func `a plan is sent as its platform, run, start and each part's id and tested repositories`() throws {
        let plan = #"{"parts":[{"id":"1","members":["a","b"],"tested":["b"]}]}"#
        let body = try Census.Server.CLI.Post.plan(Swift.Array(plan.utf8), file: "plan.json", platform: "linux", started: "2026-12-21T00:00:00Z", run: "r")
        let sent = try JSON.parse(Swift.String(decoding: body, as: Swift.UTF8.self))
        #expect(Swift.String(sent["kind"]) == "linux")
        #expect(Swift.String(sent["run"]) == "r")
        #expect(Swift.String(sent["started"]) == "2026-12-21T00:00:00Z")
        #expect(Swift.String(sent["parts"][0]["id"]) == "1")
        #expect(sent["parts"][0]["tested"].array?.map { Swift.String($0) } == ["b"])
        #expect(sent["parts"][0]["members"].array == nil)
    }

    @Test func `a probe's result is matched only when the record holds it once with its owner`() {
        func result(owner: String = "o", _ detail: String = "no fetch") -> Sweep::Sweep.Result {
            .init(name: "a", owner: owner, state: .notrun, detail: detail, part: "1")
        }
        #expect(Census.Server.CLI.Record.unmatched([result()], in: [result()]) == nil)
        #expect(Census.Server.CLI.Record.unmatched([result(owner: "")], in: [result(owner: "")]) == "no fetch")
        #expect(Census.Server.CLI.Record.unmatched([result()], in: [result("census made it")]) == "no fetch")
    }

    @Test func `a folder sends its json files by name, a folder that does not exist sends none, and a write makes its folder`() async throws {
        let folder = "/tmp/census-post-\(Swift.UInt.random(in: 0...Swift.UInt.max))"
        _ = try Census.Server.CLI.directory(folder, option: "test", creating: true)
        let root = folder + "/"
        for name in ["reading-0002.json", "reading-0001.json", "notes.txt"] {
            try await Census.Server.CLI.Read.write(Swift.Array("{}".utf8), to: root + name)
        }
        try await Census.Server.CLI.Read.write(Swift.Array("{}".utf8), to: root + "made/placement.json")
        let expanded = Census.Server.CLI.Post.expanded(["a.json", root, root + "missing/", root + "made/"])
        #expect(expanded == ["a.json", root + "reading-0001.json", root + "reading-0002.json", root + "made/placement.json"])
    }

    @Test func `a pattern sends the files it matches by their own names, whatever their folder`() async throws {
        let folder = "/tmp/census-post-\(Swift.UInt.random(in: 0...Swift.UInt.max))"
        for name in ["linux/2026-12-21-2.json", "macos/2026-12-21-1.json", "linux/2026-12-21-3.txt", "linux-probe/2026-12-20-1.json"] {
            try await Census.Server.CLI.Read.write(Swift.Array("{}".utf8), to: folder + "/records/" + name)
        }
        let records = folder + "/records/"
        #expect(
            Census.Server.CLI.Post.expanded([records + "*/*.json"]) == [
                records + "linux-probe/2026-12-20-1.json", records + "macos/2026-12-21-1.json", records + "linux/2026-12-21-2.json",
            ]
        )
        #expect(Census.Server.CLI.Post.expanded([records + "linux/2026-12-2?-*"]) == [records + "linux/2026-12-21-2.json", records + "linux/2026-12-21-3.txt"])
        #expect(Census.Server.CLI.Post.expanded([records + "windows/*.json"]).isEmpty)
        #expect(Census.Server.CLI.Post.fits("abc", "a*c") && Census.Server.CLI.Post.fits("ac", "a*c") && !Census.Server.CLI.Post.fits("abd", "a*c"))
    }

    @Test func `a pattern follows a symbolic link to a folder or to a file, and a part without a wildcard is taken as it is`() async throws {
        let folder = "/tmp/census-post-link-\(Swift.UInt.random(in: 0...Swift.UInt.max))"
        try await Census.Server.CLI.Read.write(Swift.Array("{}".utf8), to: folder + "/records/linux/2026-12-21-1.json")
        try await Census.Server.CLI.Read.write(Swift.Array("{}".utf8), to: folder + "/records/linux/2026-12-21-2.txt")
        try File.System.Link.Symbolic.create(at: try File.Path(folder + "/by-link"), pointingTo: try File.Path(folder + "/records/linux"))
        try File.System.Link.Symbolic.create(
            at: try File.Path(folder + "/records/latest.json"),
            pointingTo: try File.Path(folder + "/records/linux/2026-12-21-1.json")
        )
        let records = folder + "/records/"
        #expect(Census.Server.CLI.Post.expanded([folder + "/by-link/*.json"]) == [folder + "/by-link/2026-12-21-1.json"])
        #expect(Census.Server.CLI.Post.expanded([folder + "/by-*/2026-12-21-1.json"]) == [folder + "/by-link/2026-12-21-1.json"])
        #expect(Census.Server.CLI.Post.expanded([records + "*.json"]) == [records + "latest.json"])
    }
}
