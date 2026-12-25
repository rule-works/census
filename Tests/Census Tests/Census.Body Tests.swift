import Census
import Git
import Package
import Path
import Tagged
import Testing
import Version

@Suite struct `Census.Body Tests` {
    static let package: Census.Package.ID = "invented/post"

    static let owner: Census.Declaration.Path = ["Post", "Recording"]

    static func member(_ name: String, _ kind: Census.Member.Kind = .let, isInExtension: Bool = false, isMutating: Bool = false) -> Census.Member {
        .init(
            package: Self.package,
            target: "Post",
            owner: Self.owner,
            isInExtension: isInExtension,
            kind: kind,
            name: name,
            isMutating: isMutating,
            isStored: kind == .let,
            hasLogic: kind != .let,
            file: "Sources/Post/Post.Recording.swift"
        )
    }

    static func named(_ member: String, _ position: Census.Reference.Position, _ type: Census.Declaration.Path, in package: Census.Package.ID) -> Census.Reference.Resolved {
        .init(
            package: Self.package,
            target: "Post",
            from: Self.owner,
            member: member,
            position: position,
            type: type,
            declaring: .init(package: package, target: "Named")
        )
    }

    static func found(
        _ body: Census.Member,
        reading read: [String],
        inherits: [String] = [],
        naming: [Census.Reference.Resolved] = [],
        takes: [String] = ["throttle", "time"]
    ) throws -> [Census.Body] {
        let commit = try #require(Git.Object.ID(rawValue: String(repeating: "a", count: 40)))
        let facts = Census.Revision.Facts(
            revision: .init(repository: .init(id: .init(Self.package.underlying), origin: nil, organization: "invented"), commit: commit),
            packages: [.init(id: Self.package, name: "post", isNested: false, tools: .init(major: 6, minor: 4, patch: 0))],
            dependencies: takes.map {
                .init(package: Self.package, identity: .init($0), kind: .url, location: "https://github.com/invented/\($0)", requirement: "")
            },
            declarations: [
                .init(package: Self.package, target: "Post", path: ["Post"], kind: .enum, file: "Sources/Post/Post.swift"),
                .init(package: Self.package, target: "Post", path: Self.owner, inherits: inherits, file: "Sources/Post/Post.Recording.swift"),
            ],
            members: ["backoff", "moment", "text", "outcome"].map { Self.member($0) } + [Self.member("other()", .func), body],
            calls: read.map {
                .init(package: Self.package, target: "Post", from: Self.owner, member: body.name, name: $0, file: "Sources/Post/Post.Recording.swift")
            }
        )
        let stored = [
            Self.named("backoff", .stored, ["Throttle", "Backoff"], in: "invented/throttle"),
            Self.named("moment", .stored, ["Time", "Instant"], in: "invented/time"),
            Self.named("text", .stored, ["String"], in: "invented/string"),
            Self.named("outcome", .stored, ["Post", "Outcome"], in: Self.package),
        ]
        return [Census.Body](general: facts, resolved: stored + naming, uses: .init([]))
    }

    @Test func `an instance member that only joins the stored values of two packages it takes is found, with the highest of them`() throws {
        let found = try Self.found(Self.member("wait", .var, isInExtension: true), reading: ["backoff", "moment"])
        #expect(found == [.init(package: Self.package, target: "Post", owner: Self.owner, member: "wait", highest: "invented/throttle")])
        #expect(try Self.found(Self.member("wait", .var), reading: ["backoff", "moment"]).map(\.member) == ["wait"])
    }

    @Test(arguments: [
        ["backoff"], ["backoff", "text"], ["backoff", "moment", "outcome"], ["backoff", "moment", "other()"], [],
    ])
    func `an instance member that reads one package's value, a value or a member of its own, or nothing is not found`(read: [String]) throws {
        #expect(try Self.found(Self.member("wait", .var, isInExtension: true), reading: read) == [])
    }

    @Test func `an initializer, a mutating member, a possible witness and a member that names its own type are not found`() throws {
        let read = ["backoff", "moment"]
        #expect(try Self.found(Self.member("init(_:)", .`init`, isInExtension: true), reading: read) == [])
        #expect(try Self.found(Self.member("wait()", .func, isInExtension: true, isMutating: true), reading: read) == [])
        #expect(try Self.found(Self.member("wait", .var), reading: read, inherits: ["Waiting"]) == [])
        let own = [Self.named("wait", .return, ["Post", "Outcome"], in: Self.package)]
        #expect(try Self.found(Self.member("wait", .var, isInExtension: true), reading: read, naming: own) == [])
    }
}
