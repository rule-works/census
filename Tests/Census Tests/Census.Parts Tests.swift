import Census
import Git
import GitHub_API
import Package
import Package_Manager_Model
import Path
import Tagged
import Testing

@Suite struct `Census.Parts Tests` {
    static let package: Census.Package.ID = "invented/swift-alpha"

    static func member(_ owner: Census.Declaration.Path, _ name: String, _ kind: Census.Member.Kind) -> Census.Member {
        .init(package: Self.package, target: "Alpha", owner: owner, kind: kind, name: name, file: "Sources/Alpha/Alpha.swift")
    }

    static func call(from: Census.Declaration.Path, _ name: String, type: String) -> Census.Member.Call {
        .init(package: Self.package, target: "Alpha", from: from, name: name, type: type, file: "Sources/Alpha/Alpha.swift")
    }

    static func parts(
        _ declarations: [Census.Declaration],
        _ members: [Census.Member] = [],
        _ calls: [Census.Member.Call] = [],
        written: Set<String> = [],
        naming: [Census.Reference.Resolved] = []
    ) throws -> [[String]] {
        let slug = GitHub.API.Repository.Slug(owner: "invented", name: "swift-alpha")
        let commit = try #require(Git.Object.ID(rawValue: Swift.String(repeating: "0", count: 40)))
        let facts = Census.Revision.Facts(
            revision: .init(repository: .init(id: .init(slug.description), origin: slug, organization: "invented"), commit: commit),
            products: [.init(package: Self.package, name: "Alpha", targets: ["Alpha"])],
            targets: [.init(package: Self.package, name: "Alpha", path: "Sources/Alpha")],
            declarations: declarations,
            members: members,
            calls: calls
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
        return [Census.Parts](
            parted: facts,
            resolved: [outside] + naming,
            users: .init([], tests: []),
            beneath: .init(naming),
            written: Set(written.map { .init(package: Self.package, target: "Alpha", name: $0, expansion: "Macros.Alpha") })
        ).flatMap(\.parts).map(\.declarations)
    }

    static func named(
        from: Census.Declaration.Path,
        _ member: String,
        _ type: Census.Declaration.Path,
        _ position: Census.Reference.Position = .body,
        in package: Census.Package.ID = Self.package
    ) -> Census.Reference.Resolved {
        .init(
            package: Self.package,
            target: "Alpha",
            from: from,
            member: member,
            position: position,
            type: type,
            declaring: .init(package: package, target: package == Self.package ? "Alpha" : "Gamma")
        )
    }

    static func declaration(_ path: Census.Declaration.Path, _ kind: Census.Declaration.Kind, of aliased: String = "") -> Census.Declaration {
        .init(package: Self.package, target: "Alpha", path: path, kind: kind, cases: kind == .enum ? 0 : nil, aliased: aliased, file: "Sources/Alpha/Alpha.swift")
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

    @Test func `the namespace of the other parts is no part of its own when it has a member`() throws {
        let declarations = [
            Self.declaration(["Alpha"], .struct),
            Self.declaration(["Alpha", "Wire"], .struct),
        ]
        let members = [Self.member(["Alpha"], "init()", .`init`), Self.member(["Alpha", "Wire"], "size", .var)]
        #expect(try Self.parts(declarations, members) == [])
    }

    @Test func `a namespace beside an extension of a type from elsewhere is no part of its own`() throws {
        let declarations = [Self.declaration(["Alpha"], .struct), Self.declaration(["Alpha", "Wire"], .struct)]
        let members = [Self.member(["Alpha"], "init()", .`init`), Self.member(["Array"], "framed()", .func)]
        let calls = [Self.call(from: ["Alpha", "Wire"], "framed()", type: "")]
        #expect(try Self.parts(declarations, members, calls) == [])
    }

    @Test func `a type beside only an extension of a type from elsewhere is still a part`() throws {
        let declarations = [Self.declaration(["Alpha"], .struct)]
        let members = [Self.member(["Alpha"], "init()", .`init`), Self.member(["Array"], "framed()", .func)]
        #expect(try Self.parts(declarations, members) == [["Alpha"], ["extension Array"]])
    }

    @Test func `a type with a value of its own is a part beside the type nested in it`() throws {
        let declarations = [Self.declaration(["Secret"], .struct), Self.declaration(["Secret", "Token"], .struct)]
        let members = [Self.member(["Secret"], "bytes", .let)]
        #expect(try Self.parts(declarations, members) == [["Secret"], ["Secret.Token"]])
    }

    @Test func `two kinds of the root that need nothing more are no parts apart`() throws {
        let declarations = [
            Self.declaration(["Alpha"], .struct),
            Self.declaration(["Alpha", "Wire"], .struct),
            Self.declaration(["Alpha", "Store"], .struct),
        ]
        let members = [Self.member(["Alpha"], "init()", .`init`)]
        #expect(try Self.parts(declarations, members) == [])
    }

    @Test(arguments: [false, true])
    func `a kind whose need is beneath what the others take is no part apart`(isBeneath: Bool) throws {
        let declarations = [Self.declaration(["Alpha", "Wire"], .struct), Self.declaration(["Alpha", "Store"], .struct)]
        var naming = [
            Self.named(from: ["Alpha", "Wire"], "", ["Lower"], .stored, in: "invented/swift-delta"),
            Self.named(from: ["Alpha", "Store"], "", ["Upper"], .stored, in: "invented/swift-gamma"),
        ]
        if isBeneath {
            naming.append(
                .init(
                    package: "invented/swift-gamma",
                    target: "Gamma",
                    from: ["Upper"],
                    member: "",
                    position: .stored,
                    type: ["Lower"],
                    declaring: .init(package: "invented/swift-delta", target: "Gamma")
                )
            )
        }
        #expect(try Self.parts(declarations, naming: naming) == (isBeneath ? [] : [["Alpha.Store"], ["Alpha.Wire"]]))
    }

    @Test func `a kind of the root with an extension of a type from elsewhere is no part apart`() throws {
        let declarations = [Self.declaration(["Alpha"], .struct), Self.declaration(["Alpha", "Wire"], .struct)]
        let members = [Self.member(["Alpha"], "init()", .`init`), Self.member(["Array"], "framed()", .func)]
        let calls = [Self.call(from: ["Alpha", "Wire"], "framed()", type: "")]
        #expect(try Self.parts(declarations, members + [Self.member(["Alpha", "Wire"], "size", .var)], calls) == [])
    }

    @Test func `a root type of its own with an extension of a type from elsewhere is still found`() throws {
        let declarations = [Self.declaration(["Wire"], .struct), Self.declaration(["Store"], .struct)]
        let members = [Self.member(["Array"], "framed()", .func)]
        let calls = [Self.call(from: ["Wire"], "framed()", type: "")]
        #expect(try Self.parts(declarations, members, calls) == [["Wire", "extension Array"], ["Store"]])
    }

    @Test func `extensions of types from outside alone are glue to the platform`() throws {
        let members = [Self.member(["Set"], "init(collecting:)", .`init`), Self.member(["Sequence"], "framed", .var)]
        #expect(try Self.parts([], members) == [])
    }

    @Test func `two concepts with root types of their own are still found`() throws {
        let declarations = [Self.declaration(["Wire"], .struct), Self.declaration(["Store"], .struct)]
        #expect(try Self.parts(declarations) == [["Store"], ["Wire"]])
    }

    @Test(arguments: [(["_held"], false), (["_other"], true), (["Alpha"], false), ([], true)] as [(Set<String>, Bool)])
    func `a declaration that the package's own macro writes is no part of its own`(written: Set<String>, apart: Bool) throws {
        let declarations = [Self.declaration(["Alpha"], .enum)]
        let members = [Self.member([], "_held(_:)", .func)]
        #expect(try Self.parts(declarations, members, written: written) == (apart ? [["Alpha"], ["_held(_:)"]] : []))
    }

    @Test(arguments: [
        ("Fields", false), ("Outside.Fields", false), ("Other", true), ("", true), ("Elsewhere.Fields", false),
    ])
    func `an initializer without a label is called only where the call names its type`(written: String, apart: Bool) throws {
        let declarations = [Self.declaration(["Alpha"], .enum)]
        let members = [Self.member(["Fields"], "init(_:)", .`init`)]
        let calls = [Self.call(from: ["Alpha"], "init(_:)", type: written)]
        #expect(try Self.parts(declarations, members, calls) == (apart ? [["Alpha"], ["extension Fields"]] : []))
    }

    @Test func `a member added to a type of another target of the package is called by its name alone`() throws {
        let declarations = [
            Self.declaration(["Command"], .struct),
            Census.Declaration(package: Self.package, target: "Server", path: ["Web"], kind: .struct, file: "Sources/Server/Web.swift"),
        ]
        let members = [Self.member(["Web"], "network", .var)]
        #expect(try Self.parts(declarations, members, [Self.call(from: ["Command"], "network", type: "")]) == [])
        #expect(try Self.parts(declarations, members) == [["Command"], ["extension Web"]])
    }

    enum Linking: CaseIterable {
        case function
        case nothingAlone
        case constant
        case signature
        case instance
        case returned
        case namespaceAlone
    }

    @Test(arguments: Linking.allCases)
    func `a kind that alone needs a package is no part of a namespace whose static function it calls`(linking: Linking) throws {
        let declarations = [
            Self.declaration(["Alpha"], .enum),
            Self.declaration(["Alpha", "Site"], .struct),
            Self.declaration(["Alpha", "Place"], .struct),
        ]
        var members = [
            Census.Member(package: Self.package, target: "Alpha", owner: ["Alpha"], name: "name(of:)", isStatic: true, file: "Sources/Alpha/Alpha.swift"),
            Self.member(["Alpha", "Site"], "host", .var),
            Self.member(["Alpha", "Place"], "init(_:)", .`init`),
        ]
        let calls = [
            Self.call(from: ["Alpha", "Site"], "name(of:)", type: ""),
            Self.call(from: ["Alpha", "Place"], "name(of:)", type: ""),
        ].map { call in
            Census.Member.Call(
                package: call.package,
                target: call.target,
                from: call.from,
                member: call.from == ["Alpha", "Site"] ? "host" : "init(_:)",
                name: call.name,
                file: call.file
            )
        }
        var naming = [
            Self.named(from: ["Alpha", "Site"], "host", ["Alpha"], linking == .namespaceAlone ? .body : .parameter),
            Self.named(from: ["Alpha", "Place"], "init(_:)", ["Alpha"]),
        ]
        if linking != .nothingAlone { naming.append(Self.named(from: ["Alpha", "Place"], "init(_:)", ["Domain"], .parameter, in: "invented/swift-gamma")) }
        switch linking {
        case .function, .nothingAlone, .namespaceAlone: break
        case .constant: naming.append(Self.named(from: ["Alpha", "Place"], "init(_:)", ["Alpha"]))
        case .signature: naming.append(Self.named(from: ["Alpha", "Place"], "init(_:)", ["Alpha"], .parameter))
        case .instance: members.append(Self.member(["Alpha"], "size", .var))
        case .returned: naming.append(Self.named(from: ["Alpha"], "name(of:)", ["Alpha", "Place"], .return))
        }
        #expect(try Self.parts(declarations, members, calls, naming: naming) == (linking == .function ? [["Alpha", "Alpha.Site"], ["Alpha.Place"]] : []))
    }
}
