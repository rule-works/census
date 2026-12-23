import Census
import Git
import JSON
import Testing
import Time

@Suite struct `Census.Pages+JSON.Coded Tests` {
    static let head = Git.Object.ID(rawValue: Swift.String(repeating: "a", count: 40))!

    static func roundTrip<Value: JSON.Coded & Equatable>(_ value: Value) throws -> Value {
        try Value.deserialize(Value.serialize(value))
    }

    @Test func `a page's answer reads back as the value written`() throws {
        let check = Census.Check(
            repository: "invented/alpha",
            head: Self.head,
            kind: .linux,
            state: .red,
            detail: "it fails",
            run: "1",
            at: .init(secondsSinceUnixEpoch: 7)
        )
        #expect(try Self.roundTrip(check) == check)
        let readiness = Census.Readiness(repository: "invented/alpha", head: Self.head, reasons: [.init(.red, of: .linux, text: "red")])
        #expect(try Self.roundTrip(readiness) == readiness)
        let worklist = Census.Worklist(items: [
            .init(source: .rule(Census.Rule.allCases[0]), package: "invented/alpha", detail: "a rule"),
            .init(source: .signal(.red), package: "invented/beta", detail: "a signal"),
        ])
        #expect(try Self.roundTrip(worklist) == worklist)
    }

    @Test func `a page's input and its failure read back as the value written`() throws {
        let input = Census.Pages.Checks.Input(repository: "invented/alpha", kind: .linux, state: nil)
        #expect(try Self.roundTrip(input) == input)
        #expect(try Self.roundTrip(Census.Absence.notFound) == .notFound)
    }

    @Test func `a proof with more passing tests than tests is refused`() {
        #expect(throws: JSON.Error.self) {
            try Census.Repository.Statement.Proof.deserialize(.object([("tests", .number(1)), ("passing", .number(2))]))
        }
    }
}
