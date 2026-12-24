import Census
import Tagged
import Testing

@Suite struct `Array where Element is Census.Finding+Copies Tests` {
    static func place(_ repository: String, words: [String] = ["1"]) -> Census.Copy.Place {
        .init(
            repository: .init(repository),
            copy: .init(package: .init(repository), target: "Alpha", declaration: "Alpha.f()", digest: "body", words: words)
        )
    }

    @Test(arguments: [["1"], ["1.0"]])
    func `a copy that only a fork holds is the fork's finding, not the package's below it`(words: [String]) {
        let findings = [Census.Finding](copying: [Self.place("rule-codes/alpha"), Self.place("rule-forks/invented-alpha", words: words)])
        #expect(findings.map(\.package) == ["rule-forks/invented-alpha"])
    }

    @Test func `packages outside the forks keep their findings beside a fork's copy`() {
        let findings = [Census.Finding](
            copying: [Self.place("rule-codes/alpha"), Self.place("rule-codes/beta"), Self.place("rule-forks/invented-alpha")]
        )
        #expect(Set(findings.map(\.package)) == ["rule-codes/alpha", "rule-codes/beta", "rule-forks/invented-alpha"])
        #expect(findings.filter { $0.package != "rule-forks/invented-alpha" }.allSatisfy { !$0.detail.contains("rule-forks") })
    }

    @Test func `a fork's copy has no action, so no job deletes what its upstream declares`() {
        let findings = [Census.Finding](copying: [Self.place("rule-forks/invented-alpha"), Self.place("rule-forks/invented-beta")])
        #expect(findings.count == 2)
        #expect(findings.allSatisfy { $0.remedy?.kind == .nothing && $0.remedy?.named == "a fork keeps its upstream's declarations" })
    }
}
