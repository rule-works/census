import Census
import JSON
import Testing

@Suite struct `Census.Statements.Verdict Tests` {
    static func verdict(_ text: String) throws -> Census.Verdict {
        try .init(Census.Statements.Verdict(jsonString: text))
    }

    @Test func `a verdict on a type keeps its key and its job, and no issue`() throws {
        let duplicate = try Self.verdict(
            #"{"report":"namesake","repository":"Invented/alpha","path":"Alpha.Pair","verdict":"duplicate","job":11,"issue":"invented/alpha#4","reason":"One."}"#
        )
        #expect(duplicate == .init(namesake: "Invented/alpha", path: .init(dotted: "Alpha.Pair"), judgement: .duplicate, job: 11, reason: "One."))
        let different = try Self.verdict(#"{"report":"shape","kind":"struct","shape":"Int, String","verdict":"different","reason":"It grows."}"#)
        #expect(different == .init(shape: .struct, text: "Int, String", judgement: .different, reason: "It grows."))
    }

    @Test func `a verdict on a finding or a repository keeps where it goes and what ends it`() throws {
        let issue = try #require(Census.Exception.Issue("invented/alpha#4"))
        let excepted = try Self.verdict(
            #"{"report":"body copy","package":"invented/alpha","detail":"Alpha: Alpha.copied() has the same body as invented/beta","verdict":"exception","issue":"invented/alpha#4","who":"Ada","reason":"Until the split."}"#
        )
        #expect(excepted.key == "invented/alpha Alpha: Alpha.copied()")
        #expect(excepted.issue == issue && excepted.who == "Ada")
        let moved = try Self.verdict(#"{"report":"thinning","repository":"invented/alpha","verdict":"moves","destination":"invented/beta","reason":"It is thin."}"#)
        #expect(moved.key == "invented/alpha" && moved.destination == "invented/beta")
    }

    @Test func `a refusal of a conformance keeps its repository, target, type and conformance`() throws {
        let refused = try Self.verdict(
            #"{"report":"conformance","repository":"Invented/alpha","package":"Alpha","path":"Alpha.Pair","detail":"Hashable","verdict":"refused","issue":"invented/alpha#4","reason":"Its order has no meaning."}"#
        )
        #expect(refused.key == "invented/alpha Alpha Alpha.Pair Hashable")
        #expect(refused.judgement == .refused && refused.issue == nil)
    }

    @Test(arguments: [
        (#"{"report":"namesake","repository":"invented/alpha","path":"","verdict":"different","reason":"R."}"#, "names no repository and path"),
        (#"{"report":"shape","kind":"none","shape":"Int","verdict":"different","reason":"R."}"#, "names no kind and shape"),
        (#"{"report":"thinning","verdict":"splits","reason":"R."}"#, "names no repository"),
        (#"{"report":"body copy","package":"invented/alpha","verdict":"splits","reason":"R."}"#, "names no package and detail"),
        (#"{"report":"thinning","repository":"invented/alpha","verdict":"rule","issue":"three","reason":"R."}"#, "names an issue that is no owner/name#number"),
        (#"{"report":"thinning","repository":"invented/alpha","verdict":"moves","reason":"R."}"#, "what moves names the package it moves to"),
        (#"{"report":"thinning","repository":"invented/alpha","verdict":"splits","reason":""}"#, "a verdict says why"),
        (#"{"report":"conformance","repository":"invented/alpha","path":"Pair","verdict":"refused","reason":"R."}"#, "names no repository, package and path"),
        (#"{"report":"conformance","repository":"invented/alpha","package":"Alpha","path":"Pair","verdict":"refused","reason":""}"#, "a verdict says why"),
    ])
    func `a verdict that lacks a part is refused with what it lacks`(text: String, reason: String) {
        #expect(throws: Census.Statements.Refusal(reason)) { try Self.verdict(text) }
    }
}
