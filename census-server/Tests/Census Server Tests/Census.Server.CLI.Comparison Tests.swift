import Census
@testable import Census_Server
import Git
import JSON
import Testing

@Suite struct `Census.Server.CLI.Comparison Tests` {
    @Test func `a comparison is a line of the fork, then one per platform and one per measure`() throws {
        let baseline = try #require(Git.Object.ID(rawValue: "000000000000000000000000000000000000000a"))
        let lines = Census.Server.CLI.Comparison.lines(
            of: .init(
                repository: "stack/fork",
                version: "1.4.2",
                baseline: baseline,
                builds: [.init(platform: .linux)],
                measures: [.init(metric: .wall, platform: .linux, suite: "parse", before: 9, after: 4)]
            )
        )
        #expect(lines.count == 3)
        #expect(lines.first.map { Swift.String($0["baseline"]) } == baseline.description)
        #expect(lines.first.map { Swift.String($0["version"]) } == "1.4.2")
        #expect(lines.first?["head"].isNull == true)
        #expect(lines.last.flatMap { Swift.Int($0["before"]) } == 9)
        #expect(lines.last.flatMap { Swift.Int($0["after"]) } == 4)
    }

    @Test func `a comparison names its fork as owner and name`() {
        var command = Census.Server.CLI.Comparison(database: "census.sqlite", repository: "fork")
        #expect(throws: (any Swift.Error).self) { try command.validate() }
        command.repository = "stack/fork"
        #expect(throws: Never.self) { try command.validate() }
    }
}
