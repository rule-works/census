import Census
import Testing

@testable import Census_Server

@Suite struct `Census.Server.CLI.Post Tests` {
    @Test func `a refusal for the secret or the rate and a server's failure are tried again, another refusal is not`() {
        #expect([401, 429, 500, 502, 503].allSatisfy(Census.Server.CLI.Post.retried))
        #expect(![400, 403, 404, 413, 422].contains(where: Census.Server.CLI.Post.retried))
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
}
