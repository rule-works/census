import Cardinal
import Census
import Git
import Testing
import Time

@Suite struct `Census.Replay Tests` {
    static func check(_ mebibytes: [UInt], running: Cardinal = 0) -> Census.Check {
        .init(
            replay: .init(
                repository: "invented/alpha",
                head: Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!,
                run: "https://invented.example/runs/1",
                at: .init(secondsSinceUnixEpoch: 1),
                resident: mebibytes.map { Cardinal($0 << 20) },
                running: running
            )
        )
    }

    @Test func `memory that rises on every pass after the first, past the allowance, is red`() {
        let check = Self.check([50, 100, 120, 140, 160, 180])
        #expect(check.kind == .replay)
        #expect(check.state == .red)
        #expect(check.detail.hasPrefix("memory keeps growing across the passes, by 80 MiB after the first;"))
    }

    @Test func `memory that settles, or rises by less than the allowance, is green`() {
        #expect(Self.check([50, 100, 130, 130, 130, 130]).state == .green)
        #expect(Self.check([50, 100, 102, 104, 106, 108]).state == .green)
    }

    @Test func `a statement that still runs after the load is red`() {
        let check = Self.check([50, 100, 100, 100, 100, 100], running: 2)
        #expect(check.state == .red)
        #expect(check.detail.hasPrefix("2 statements still ran after the load was over;"))
    }

    @Test func `fewer passes than the judgement needs are not measured`() {
        #expect(Self.check([50, 100, 120]).state == .notrun)
    }
}
