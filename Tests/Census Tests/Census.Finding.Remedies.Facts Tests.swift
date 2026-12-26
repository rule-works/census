import Census
import Path
import Tagged
import Testing

@Suite struct `Census.Finding.Remedies.Facts Tests` {
    static func member(_ owner: Census.Declaration.Path, _ name: Swift.String, inExtension: Swift.Bool = false) -> Census.Member {
        .init(package: "plum", target: "Plum", owner: owner, isInExtension: inExtension, name: name, file: "Plum.swift")
    }

    @Test func `of the facts read, the members that hold a copy, the requirements of protocols and the types that declare them are kept`() {
        let copy = Census.Copy(package: "plum", target: "Plum", declaration: "Stone.weigh", digest: "d")
        var facts = Census.Finding.Remedies.Facts(copies: [.init(repository: "rule-codes/plum", copy: copy)], passages: [])
        facts.keep(declarations: [
            .init(package: "plum", target: "Plum", path: "Weighing", kind: .protocol, file: "Plum.swift"),
            .init(package: "plum", target: "Plum", path: "Stone", kind: .struct, file: "Plum.swift"),
        ])
        facts.keep(members: [
            Self.member("Stone", "weigh"),
            Self.member("Stone", "count"),
            Self.member("Weighing", "weigh"),
            Self.member("Weighing", "given", inExtension: true),
        ])

        #expect(facts.members.map(\.name) == ["weigh", "weigh"])
        #expect(facts.declarations.map(\.kind) == [.protocol, .struct])
    }
}
