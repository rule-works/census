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

    static let succession = Census.RFC.Succession([
        .init(document: .init(1), relation: .replaced, later: .init(2)), .init(document: .init(2), relation: .replaced, later: .init(3)),
        .init(document: .init(1), relation: .changed, later: .init(4)),
    ])

    @Test(arguments: [("ietf-rfc-1", "ietf-rfc-2"), ("ietf-rfc-3", "ietf-rfc-1")], [["1"], ["2"]])
    func `a standard and one that replaced it, directly or not, are no copies of each other`(pair: (String, String), words: [String]) {
        let places = [Self.place("rule-codes/" + pair.0), Self.place("rule-codes/" + pair.1, words: words)]
        #expect([Census.Finding](copying: places).count == 2)
        #expect([Census.Finding](copying: places, succession: Self.succession).isEmpty)
    }

    @Test func `a standard and one that only changed it are copies`() {
        let places = [Self.place("rule-codes/ietf-rfc-1"), Self.place("rule-codes/ietf-rfc-4")]
        #expect([Census.Finding](copying: places, succession: Self.succession).count == 2)
    }

    @Test func `a third package's copy is found in both standards, and names neither beside the other`() {
        let places = ["ietf-rfc-1", "ietf-rfc-2", "alpha"].map { Self.place("rule-codes/" + $0) }
        let findings = [Census.Finding](copying: places, succession: Self.succession)
        #expect(findings.count == 3)
        #expect(findings.filter { $0.package != "rule-codes/alpha" }.allSatisfy { $0.detail.hasSuffix(" has the same body as rule-codes/alpha Alpha: Alpha.f()") })
    }

    @Test func `a fork's copy has no action, so no job deletes what its upstream declares`() {
        let findings = [Census.Finding](copying: [Self.place("rule-forks/invented-alpha"), Self.place("rule-forks/invented-beta")])
        #expect(findings.count == 2)
        #expect(findings.allSatisfy { $0.remedy?.kind == .nothing && $0.remedy?.named == "a fork keeps its upstream's declarations" })
    }
}
