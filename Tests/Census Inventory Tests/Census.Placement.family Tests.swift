import Census
import GitHub
import Testing

@Suite struct `Census.Placement.family Tests` {
    static func placement(
        archived: Bool = false,
        _ statement: Census.Repository.Statement
    ) -> Census.Placement {
        .init(repository: .init("stack/alpha")!, visibility: .public, archived: archived, statement: statement)
    }

    @Test func `a stated family stands`() {
        #expect(Self.placement(.init(class: .control, readme: "F")).family == "F")
    }

    @Test(arguments: [Census.Repository.Class.atom, .standard, .composition, .extensions, .preInstitute])
    func `a library with no stated family is E`(_ stated: Census.Repository.Class) {
        #expect(Self.placement(.init(class: stated)).family == "E")
    }

    @Test func `a repository with no class is E`() {
        #expect(Self.placement(.init()).family == "E")
    }

    @Test func `a fork, an archived repository and a product have none`() {
        #expect(Self.placement(.init(class: .standard, upstream: "https://example.invalid/alpha")).family == nil)
        #expect(Self.placement(archived: true, .init(class: .atom)).family == nil)
        #expect(Self.placement(.init(class: .product)).family == nil)
    }
}
