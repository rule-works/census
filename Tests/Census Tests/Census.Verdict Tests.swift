import Census
import JSON
import Testing

@Suite struct `Census.Verdict Tests` {
    @Test(
        arguments: [
            (Census.Rule.unlinkedParts, "Plum: 3 parts share no type: A; B; C", "Plum: 2 parts share no type: A; B"),
            (.bodyCopy, "Plum: Plum.f() has the same body as stack/pear Pear: Pear.h()", "Plum: Plum.f() has the same body as stack/fig Fig: Fig.g()"),
            (.repeatedPassage, "Plum: Plum.f() repeats statements of stack/plum Plum: Plum.g()", "Plum: Plum.f() repeats statements of stack/plum Plum: Plum.h()"),
            (.sharedPassage, "Plum: Plum.f() shares statements with stack/pear Pear: Pear.h()", "Plum: Plum.f() shares statements with stack/fig Fig: Fig.g()"),
            (
                .lowerPassage, "Plum: Plum.f() has statements a package it takes has: stack/pear Pear: Pear.h()",
                "Plum: Plum.f() has statements a package it takes has: stack/fig Fig: Fig.g()"
            ),
            (.sharedNumber, "Plum: Plum.f() writes the number 0xcbf29ce4, as does stack/pear Pear: Pear.h()", "Plum: Plum.f() writes the number 0xcbf29ce4, as does stack/fig Fig: Fig.g()"),
            (.generalBody, "Plum: Plum.f() names no type of a package", "Plum: Plum.f() names at most stack/kernel"),
        ]
    )
    func `a verdict stays on a finding while what the rule says of its place changes`(_ rule: Census.Rule, _ before: String, _ after: String) {
        let verdict = Census.Verdict(finding: .init(rule: rule, package: "Stack/plum", detail: before), judgement: .removed, reason: "unused")
        let judged = Census.Judged([.init(rule: rule, package: "stack/plum", detail: after)], by: [verdict], open: [])
        #expect(judged.findings.map(\.verdict) == [verdict])
    }

    @Test func `a verdict on another place of the package does not hold`() {
        let verdict = Census.Verdict(
            finding: .init(rule: .bodyCopy, package: "stack/plum", detail: "Plum: Plum.f() has the same body as stack/pear Pear: Pear.h()"),
            judgement: .removed,
            reason: "unused"
        )
        let other = Census.Finding(rule: .bodyCopy, package: "stack/plum", detail: "Plum: Plum.g() has the same body as stack/pear Pear: Pear.h()")
        #expect(Census.Judged([other], by: [verdict], open: []).findings == [other])
    }

    @Test func `a verdict is refused that does not fit what it judges, or does not name what it needs`() throws {
        let finding = Census.Finding(rule: .unlinkedParts, package: "stack/plum", detail: "Plum: 2 parts share no type: A; B")
        let issue = try #require(Census.Exception.Issue("stack/plum#3"))
        func refusal(
            _ judgement: Census.Verdict.Judgement,
            job: Census.Verdict.Job? = nil,
            to destination: Census.Package.ID? = nil,
            issue: Census.Exception.Issue? = nil,
            who: String? = nil
        ) -> String? {
            Census.Verdict.refusal(of: .init(finding: finding, judgement: judgement, job: job, destination: destination, issue: issue, who: who, reason: "why"))
        }
        #expect(refusal(.duplicate, job: 1) != nil)
        #expect(refusal(.moves) != nil && refusal(.moves, to: "stack/pear") == nil)
        #expect(refusal(.splits) == nil && refusal(.connects) == nil && refusal(.removed) == nil)
        #expect(refusal(.rule) != nil && refusal(.rule, job: 2) == nil && refusal(.rule, issue: issue) == nil)
        #expect(refusal(.exception, issue: issue) != nil && refusal(.exception, who: "law") != nil)
        #expect(refusal(.exception, issue: issue, who: "law") == nil)
        #expect(Census.Verdict.refusal(of: .init(shape: .struct, text: "(Int, Int)", judgement: .splits, reason: "why")) != nil)
    }

    @Test func `a verdict shows nothing of a repository the reader does not see`() throws {
        let issue = try #require(Census.Exception.Issue("stack/hidden#3"))
        let finding = Census.Finding(rule: .unlinkedParts, package: "stack/plum", detail: "Plum: 2 parts share no type: A; B")
        let verdict = Census.Verdict(finding: finding, judgement: .moves, destination: "stack/hidden", issue: issue, reason: "why")
        let shown = verdict.shown { $0 == "stack/hidden" }
        #expect(shown.destination == nil && shown.issue == nil && shown.judgement == .moves)
    }

    @Test func `a repository's thinning is judged by its name`() {
        let plum = Census.Thinning.Repository(repository: "stack/plum", class: .host, root: .init(lines: 0, targets: 0), leaf: .init(lines: 900, targets: 2), signal: "heavy host")
        let verdict = Census.Verdict(report: .thinning, key: Census.Verdict.key(thinning: "Stack/Plum"), judgement: .exception, issue: .init("stack/plum#3"), who: "law", reason: "why")
        let thinning = Census.Thinning(repositories: [plum], imports: [])
        #expect(thinning.judged(by: [verdict], open: []).repositories.map(\.verdict) == [verdict])
        let excepted = thinning.judged(by: [verdict], open: ["stack/plum#3"])
        #expect(excepted.repositories.isEmpty && excepted.exceptions?.map(\.verdict) == [verdict])
    }
}
