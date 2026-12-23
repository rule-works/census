import Census
import Census_Inventory
@testable import Census_Server
import JSON
import Testing

@Suite struct `Census.Server.CLI.Report Tests` {
    @Test func `a record holds each JSON line as printed, and census reads it back`() throws {
        let lines = """
            {"module": "Box", "symbol": "Box.flatten()", "kind": "method", "word": "flatten", "state": "unused", "dependents": []}
            warning: not a JSON line
            {"package": "box", "dependents": [], "symbols": 1, "unused symbols": 1, "names": 1, "unused names": 1}
            """
        let record = Census.Server.CLI.Report.record(
            lines,
            repository: "stack/box",
            head: "000000000000000000000000000000000000000a",
            platform: "linux",
            run: "https://invented.example/runs/1",
            started: "2026-01-02T04:05:06Z"
        )
        #expect(record["lines"].array?.count == 2)
        let unused = try Census.Unused(parsing: Array(record.serialize().utf8))
        #expect(unused.repository == "stack/box")
        #expect(unused.unused.map(\.name) == ["Box.flatten()"])
    }

    @Test func `a record of requests closes with the instance, and census divides its memory into a budget`() throws {
        let report = Census.Server.CLI.Report(kind: "requests", memory: 1_000_000, atOnce: 10)
        let record = Census.Server.CLI.Report.record(
            #"{"target":"Box Server","growth":"GET /box","size":1024,"small":10,"large":20,"small bytes":60000,"large bytes":120000}"#,
            repository: "stack/box",
            head: "000000000000000000000000000000000000000a",
            platform: "linux",
            run: "https://invented.example/runs/1",
            started: "2026-01-02T04:05:06Z",
            closing: report.closing
        )
        let requests = try Census.Requests(parsing: Array(record.serialize().utf8))
        #expect(requests.budget == 100_000)
        #expect(requests.measured.map(\.call) == ["GET /box"])
        #expect(requests.measured.map(\.exceeds) == [true])
    }

    @Test(arguments: [(nil, 10), (1_000_000, nil), (0, 10), (1_000_000, 0)] as [(Int?, Int?)])
    func `requests without the memory left free or the number at once are refused`(memory: Int?, atOnce: Int?) {
        var report = Census.Server.CLI.Report(
            kind: "requests",
            repository: "stack/box",
            run: "https://invented.example/runs/1",
            checkout: ".",
            lines: "lines.jsonl",
            memory: memory,
            atOnce: atOnce
        )
        #expect(throws: (any Error).self) { try report.validate() }
    }
}
