#if Store && Rules
    public import Census
    import Census_Rules
    import Census_SQL
    import Census_Store
    import Git
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    import Package
    import Path
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func usage<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            func file(_ words: Swift.String) -> Path { .invented("Sources/\(words)/\(words).swift") }
            func made(
                _ class: Census.Repository.Class,
                _ words: Swift.String,
                taking: [Swift.String] = [],
                declaring types: [Census.Declaration.Path] = []
            ) -> Census.Revision.Facts {
                let name = Package::Package.Target.Name(words)
                var facts = library(
                    `class`,
                    words,
                    dependencies: taking.map { slug($0) },
                    products: [.init(words)],
                    targets: [name],
                    types: []
                )
                facts.declarations = types.map { .init(package: package(words), target: name, path: $0, file: file(words)) }
                facts.members = []
                facts.uses = []
                return facts
            }
            func member(
                _ words: Swift.String,
                _ owner: Census.Declaration.Path,
                _ name: Swift.String,
                passing passes: Swift.String = ""
            ) -> Census.Member {
                .init(
                    package: package(words),
                    target: .init(words),
                    owner: owner,
                    name: name,
                    isStatic: true,
                    file: file(words),
                    passes: passes
                )
            }
            func writes(_ words: Swift.String, _ names: [Swift.String]) -> [Census.Member.Use] {
                names.map { .init(package: package(words), target: .init(words), name: $0) }
            }
            func names(
                _ user: Swift.String,
                _ target: Swift.String,
                _ type: Census.Declaration.Path,
                in declaring: Swift.String
            ) -> Census.Reference.Resolved {
                .init(
                    package: package(user),
                    target: .init(target),
                    type: type,
                    declaring: .init(package: package(declaring), target: .init(declaring))
                )
            }

            var base = made(.atom, "base", declaring: ["Base"])
            base.members = [member("base", "Base", "make(_:)")]
            let middle = made(.composition, "middle", taking: ["base"], declaring: ["Middle"])
            var shim = made(.composition, "shim", taking: ["base"], declaring: ["Shim"])
            shim.members = [
                member("shim", "Shim", "made(_:)", passing: "Base|make(_:)"),
                member("shim", "Shim", "both(_:)", passing: "Base|make(_:)"),
            ]
            shim.uses = writes("shim", ["make(_:)"])
            let relay = made(.composition, "relay", taking: ["middle"])
            var user = made(.composition, "user", taking: ["middle", "shim", "lone"])
            user.uses = writes("user", ["made(_:)", "both(_:)", "make(_:)", "alone()", "shared()"])
            var second = made(.composition, "second", taking: ["middle", "shim", "lone"])
            second.uses = writes("second", ["both(_:)", "shared()"])
            var lone = made(.atom, "lone", declaring: ["Alone", "Pair", "Dead", "Tested", "Described"])
            lone.declarations = lone.declarations.map { declaration in
                guard declaration.path == "Described" else { return declaration }
                return .init(
                    package: declaration.package,
                    target: declaration.target,
                    path: declaration.path,
                    inherits: ["CustomStringConvertible"],
                    file: declaration.file
                )
            }
            lone.members = [
                member("lone", "Pair", "alone()"),
                member("lone", "Pair", "shared()"),
                member("lone", "Pair", "mine()"),
                member("lone", "Pair", "nobody()"),
                member("lone", "Described", "description"),
            ]
            lone.calls = [.init(package: package("lone"), target: "lone", name: "mine()", file: file("lone"))]
            lone.declarations.append(.init(package: package("lone"), target: "lone", path: "Described.Failure", file: file("lone")))
            lone.declarations.append(.init(package: package("lone"), target: "lone Tests", path: "Suite", file: file("lone")))
            lone.declarations.append(.init(package: package("lone"), target: "lone", path: "Checked", file: file("lone")))
            let frozen = made(.composition, "frozen", declaring: ["Frozen"])
            var blind = made(.composition, "blind", taking: ["frozen"])
            blind.failures = [.init(package: package("blind"), reason: "the manifest does not evaluate")]

            let resolved: [Census.Reference.Resolved] = [
                names("relay", "relay", "Base", in: "base"),
                names("shim", "shim", "Base", in: "base"),
                names("user", "user", "Middle", in: "middle"),
                names("second", "second", "Middle", in: "middle"),
                names("user", "user", "Shim", in: "shim"),
                names("second", "second", "Shim", in: "shim"),
                names("user", "user", "Alone", in: "lone"),
                names("user", "user", "Pair", in: "lone"),
                names("second", "second", "Pair", in: "lone"),
                names("second", "second Tests", "Tested", in: "lone"),
                names("user", "user", "Described", in: "lone"),
                names("second", "second", "Described", in: "lone"),
                .init(package: package("lone"), target: "lone Tests", type: "Checked", declaring: .init(package: package("lone"), target: "lone")),
            ]
            let store = Census.Store(database)
            let rules = Census.Rules(database)
            let revisions = [base, middle, shim, relay, user, second, lone, frozen, blind]
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            _ = try await store.ingest(
                .init(judging: .init(name: "usage", at: .init(secondsSinceUnixEpoch: 1_795_000_300), revisions: revisions, resolved: resolved))
            )
            _ = try await store.derive()

            var violations: [Violation] = []
            let kept = try await database.read { connection throws(ISO.`9075`.Error) in
                try Census.Finding.Stored.of(1, rules: Census.Rule.usage).fetch.count(connection)
            }
            if kept != 0 {
                violations.append(.init(law: "no run stores a finding of the use graph", expected: "none", actual: "some"))
            }
            if !(try await rules.findings()).allSatisfy({ !Census.Rule.usage.contains($0.rule) }) {
                violations.append(.init(law: "the use graph only counts: no list holds it unasked", expected: "none", actual: "some"))
            }
            func expect(_ law: Swift.String, _ rule: Census.Rule, _ expected: [Swift.String]) async throws(ISO.`9075`.Error) {
                let found = try await rules.findings(of: [rule]).map(\.detail).sorted()
                if found != expected.sorted() { violations.append(.init(law: law, expected: "\(expected.sorted())", actual: "\(found)")) }
            }
            try await expect(
                "a declaration that only passes on to a lower one and has one user package is named, one with two is not",
                .forwarded,
                ["shim: Shim.made(_:) only passes on to Base.make(_:); its one user stack/user calls that"]
            )
            try await expect(
                "a dependency taken only for what a lower package offers is named, one whose own type is used is not",
                .relayed,
                ["stack/middle: taken only for what stack/base offers"]
            )
            try await expect(
                "a declaration one other package uses is named, one two use and a witness are not",
                .single,
                [
                    "lone: Alone is used by stack/user alone",
                    "lone: Pair.alone() is used by stack/user alone",
                    "lone: Tested is used by stack/second alone",
                ]
            )
            try await expect(
                "a declaration nothing reaches is named, one only its own tests use too; not a suite, one its own target calls or one an unread repository may use",
                .unreached,
                [
                    "lone: Checked is reached by no product and no other package's test",
                    "lone: Dead is reached by no product and no other package's test",
                    "lone: Pair.nobody() is reached by no product and no other package's test",
                ]
            )
            let levels = try await rules.findings(of: [.single]).map { $0.move?.level }
            if levels != [.warning, .warning, .warning] {
                violations.append(.init(law: "a finding of an atom is a warning and carries its move", expected: "3 warnings", actual: "\(levels)"))
            }
            return violations
        }
    }
#endif
