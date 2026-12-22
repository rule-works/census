import Census
import Git
import Package
import Path
import Tagged
import Testing
import Time
import Version

@Suite struct `Census.Body.Trial Tests` {
    static func facts(
        _ repository: Census.Repository.ID,
        takes: [String] = [],
        members: [Census.Member] = []
    ) -> Census.Revision.Facts {
        let package = Census.Package.ID(repository.underlying)
        return .init(
            revision: .init(repository: .init(id: repository, origin: nil, organization: "invented"), commit: .init(rawValue: String(repeating: "a", count: 40))!),
            packages: [.init(id: package, name: "invented", isNested: false, tools: .init(parsing: "6.4")!)],
            dependencies: takes.map { .init(package: package, identity: .init($0), kind: .url, location: "https://github.com/invented/\($0)", requirement: "") },
            members: members
        )
    }

    @Test func `a library's logic that names no type of its own says what it names and the lowest package taking it`() {
        let member = Census.Member(package: "invented/top", target: "Top", owner: "Swift.Int", name: "doubled()", hasLogic: true, file: "Int.swift")
        let reading = Census.Run.Reading(
            name: "invented",
            at: .init(secondsSinceUnixEpoch: 1_795_000_000),
            revisions: [
                Self.facts("invented/base"),
                Self.facts("invented/left", takes: ["base"]),
                Self.facts("invented/both", takes: ["base", "left"]),
                Self.facts("invented/top", takes: ["both"], members: [member]),
            ],
            resolved: ["invented/base", "invented/left"].map { declaring in
                .init(
                    package: "invented/top",
                    target: "Top",
                    from: "Swift.Int",
                    member: "doubled()",
                    type: "Some",
                    declaring: .init(package: .init(declaring), target: "Some")
                )
            }
        )
        let found = [Census.Body.Trial](trial: reading, classes: ["invented/top": .atom])
        #expect(found.map(\.named) == [["invented/base", "invented/left"]])
        #expect(found.map(\.lowest) == ["invented/left"])
        #expect(found.map(\.kinds) == [[]])
        #expect([Census.Body.Trial](trial: reading, classes: ["invented/top": .product]).isEmpty)
    }
}
