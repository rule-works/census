#if Store && Rules
    public import Census
    import Census_Rules
    import Census_Store
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    import Package
    import Path
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func unreached<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            func words(_ class: Census.Repository.Class, _ isPublic: Bool) -> Swift.String {
                (isPublic ? "open-" : "closed-") + `class`.description
            }
            func made(
                _ class: Census.Repository.Class,
                _ words: Swift.String,
                taking: [Swift.String] = [],
                declaring declared: [(Census.Declaration.Path, Census.Access)] = [("Dead", .public), ("Hidden", .internal)]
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
                facts.declarations = declared.map { path, access in
                    .init(
                        package: package(words),
                        target: name,
                        path: path,
                        access: access,
                        file: .invented("Sources/\(words)/\(words).swift")
                    )
                }
                facts.members = []
                facts.uses = []
                return facts
            }

            var revisions: [Census.Revision.Facts] = []
            var placements: [(words: Swift.String, class: Census.Repository.Class, visibility: GitHub.API.Repository.Visibility)] = []
            for held in Census.Repository.Class.allCases {
                for isPublic in [true, false] {
                    revisions.append(made(held, words(held, isPublic), taking: held == .composition ? ["floor"] : []))
                    placements.append((words(held, isPublic), held, isPublic ? .public : .private))
                }
            }
            revisions.append(made(.standard, "floor", declaring: []))
            placements.append(("floor", .standard, .public))
            revisions.append(made(.product, "sold", declaring: [("Dead", .public)]))
            placements.append(("sold", .product, .public))
            var taker = made(.instance, "taker", taking: ["sold"], declaring: [])
            taker.failures = [.init(package: package("taker"), reason: "the manifest does not evaluate")]
            revisions.append(taker)
            placements.append(("taker", .instance, .private))

            let store = Census.Store(database)
            let rules = Census.Rules(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            let stated = try await store.state(
                placements.map { (slug($0.words), .init(stating: .init(class: Census.Repository.Class.computed.contains($0.class) ? nil : $0.class))) },
                placing: placements.map { .init(repository: slug($0.words), visibility: $0.visibility, archived: false) },
                at: .init(secondsSinceUnixEpoch: 1_795_000_000)
            )
            if case .failure(let refusal) = stated {
                return [.init(law: "the repositories are placed", expected: "no refusal", actual: "\(refusal)")]
            }
            _ = try await store.ingest(.init(judging: .init(name: "unreached", at: .init(secondsSinceUnixEpoch: 1_795_000_300), revisions: revisions)))
            _ = try await store.derive()

            let found = try await rules.findings(of: Census.Rule.usage)
            func asked(_ words: Swift.String) -> [Swift.String] {
                found.filter { $0.package == package(words) }
                    .map {
                        let move = $0.move
                        return "\($0.rule) \(move?.declaration ?? "") \(move?.replacement ?? "") \(move?.level.rawValue ?? "") \($0.remedy?.kind.rawValue ?? "-")"
                    }
                    .sorted()
            }
            func deleted(_ level: Census.Finding.Move.Level) -> [Swift.String] {
                ["Dead", "Hidden"].map { "unreached declaration \($0) delete \(level.rawValue) -" }
            }
            var violations: [Violation] = []
            func expect(_ words: Swift.String, _ expected: [Swift.String]) {
                if asked(words) != expected { violations.append(.init(law: "what \(words) is asked", expected: "\(expected)", actual: "\(asked(words))")) }
            }
            for held in Census.Repository.Class.allCases {
                let level: Census.Finding.Move.Level = held == .atom || held == .standard ? .warning : .error
                if held == .product || held == .host {
                    expect(words(held, true), deleted(.error))
                } else if Census.Repository.Class.libraries.contains(held) {
                    expect(
                        words(held, true),
                        ["unreached declaration Dead judge warning none", "unreached declaration Hidden delete \(level.rawValue) -"]
                    )
                } else {
                    expect(words(held, true), [])
                }
                expect(words(held, false), held == .fork ? [] : deleted(level))
            }
            expect("sold", [])
            return violations
        }
    }
#endif
