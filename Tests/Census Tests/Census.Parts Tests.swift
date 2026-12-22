import Census
import Git
import GitHub
import Package
import Package_Manager_Model
import Path
import Tagged
import Testing

@Suite struct `Census.Parts Tests` {
    static let package: Census.Package.ID = "invented/swift-alpha"

    static func parts(_ declarations: [Census.Declaration]) throws -> [[String]] {
        let slug = GitHub.Repository.Slug(owner: "invented", name: "swift-alpha")
        let commit = try #require(Git.Object.ID(rawValue: Swift.String(repeating: "0", count: 40)))
        let facts = Census.Revision.Facts(
            revision: .init(repository: .init(id: .init(slug.description), origin: slug, organization: "invented"), commit: commit),
            products: [.init(package: Self.package, name: "Alpha", targets: ["Alpha"])],
            targets: [.init(package: Self.package, name: "Alpha", path: "Sources/Alpha")],
            declarations: declarations
        )
        let outside = Census.Reference.Resolved(
            package: Self.package,
            target: "Alpha",
            from: ["Alpha"],
            member: "",
            position: .stored,
            type: ["Value"],
            declaring: .init(package: "invented/swift-beta", target: "Beta")
        )
        return [Census.Parts](parted: facts, resolved: [outside], users: .init([], tests: [])).flatMap(\.parts).map(\.declarations)
    }

    static func declaration(_ path: Census.Declaration.Path, _ kind: Census.Declaration.Kind, of aliased: String = "") -> Census.Declaration {
        .init(package: Self.package, target: "Alpha", path: path, kind: kind, aliased: aliased, file: "Sources/Alpha/Alpha.swift")
    }

    @Test(arguments: ["`Internet Protocol`", "`Internet Protocol`<Int>"])
    func `a top level typealias is in the part of the type it names`(aliased: String) throws {
        let declarations = [Self.declaration(["Internet Protocol"], .enum), Self.declaration(["IP"], .typealias, of: aliased)]
        #expect(try Self.parts(declarations) == [])
    }

    @Test func `a top level typealias of a type from elsewhere is a part of its own`() throws {
        let declarations = [Self.declaration(["Alpha"], .enum), Self.declaration(["Count"], .typealias, of: "Swift.Int")]
        #expect(try Self.parts(declarations) == [["Alpha"], ["Count"]])
    }

    @Test func `a typealias of a namespace that only encloses types is no part of its own`() throws {
        let declarations = [
            Self.declaration(["Alpha"], .enum),
            Self.declaration(["Alpha", "Value"], .struct),
            Self.declaration(["A"], .typealias, of: "Alpha"),
        ]
        #expect(try Self.parts(declarations) == [])
    }
}
