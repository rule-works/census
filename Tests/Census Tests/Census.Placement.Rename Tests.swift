import Census
import GitHub_API
import Tagged
import Testing

@Suite struct `Census.Placement.Rename Tests` {
    static let renamed = Census.Placement(repository: .init("invented/new")!, visibility: .public, archived: false, statement: .init(former: ["Invented/Old"]))

    @Test func `a former name leads to the repository that had it`() {
        #expect(Census.Placement.renames(of: [Self.renamed]) == ["invented/old": "invented/new"])
    }

    @Test func `a former name that a repository carries again is that repository's own`() {
        let forwarder = Census.Placement(repository: .init("invented/old")!, visibility: .public, archived: false)
        #expect(Census.Placement.renames(of: [Self.renamed, forwarder]).isEmpty)
    }
}
