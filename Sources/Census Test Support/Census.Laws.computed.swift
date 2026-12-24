#if Store && Rules
    public import Census
    import Census_Rules
    import Census_SQL
    import Census_Store
    import GitHub_API
    public import ISO_9075_Call_Level_Interface
    import Package_Manager_Model
    import Tagged

    extension Census.Laws {
        public static func computed<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            func takes(_ class: Census.Repository.Class?, _ name: String, _ taken: String...) -> Census.Revision.Facts {
                var facts = Case.invented(`class` ?? .atom, name, takes: taken.map { Census.Laws.slug($0) })
                facts.class = `class`
                return facts
            }
            func classes() async throws(ISO.`9075`.Error) -> [String] {
                let graph = try await database.read { connection throws(ISO.`9075`.Error) -> Census.Graph in
                    guard let run = try Census.Query.Latest().run(connection) else { return Census.Graph(nodes: [], edges: [], candidates: []) }
                    return try Census.Query.Graph(of: run).run(connection)
                }
                return graph.nodes.map { "\($0.package): \($0.class)" }.sorted()
            }
            func expected(_ classes: [(String, Census.Repository.Class)]) -> [String] {
                classes.map { "\(Census.Laws.package($0.0)): \($0.1)" }.sorted()
            }
            var gated = takes(nil, "psi", "xi")
            gated.gate(.init(Census.Laws.identity("xi")))
            var command = takes(nil, "omega", "xi")
            let package = command.packages[0].id
            command.targets.append(.init(package: package, name: "Omega CLI", kind: .executable, path: .invented("Sources/Omega CLI")))
            command.requirements = [.init(package: package, target: "Omega CLI", name: "Xi", provider: .init(Census.Laws.identity("xi")))]
            var runner = takes(nil, "beta", "xi")
            let fixture = runner.packages[0].id
            runner.targets.append(.init(package: fixture, name: "Runner", kind: .executable, path: .invented("Tests/Fixtures/Runner")))
            runner.requirements = [.init(package: fixture, target: "Runner", name: "Xi", provider: .init(Census.Laws.identity("xi")))]
            var bare = takes(nil, "bare")
            bare.products = []
            let others = [
                takes(nil, "nu"), takes(.standard, "xi"), takes(.extensions, "standard-library-extensions"), takes(nil, "pi", "xi"), takes(nil, "rho", "pi"),
                takes(.atom, "sigma", "rho"), takes(.composition, "tau", "omicron"), takes(nil, "chi", "standard-library-extensions"), gated, command, runner, bare,
            ]
            let classed: [(String, Census.Repository.Class)] = [
                ("nu", .atom), ("xi", .standard), ("standard-library-extensions", .extensions), ("pi", .composition), ("rho", .composition),
                ("sigma", .composition), ("chi", .atom), ("psi", .composition), ("omega", .composition), ("beta", .atom),
            ]
            let store = Census.Store(database)
            _ = try await store.ingest(Case.fleet(others + [takes(nil, "omicron", "nu")]))
            expect(
                """
                a library that takes only atoms is an atom and every other a composition, whatever class it was read with, through what it takes, \
                behind a trait and in a command too; standard-library-extensions counts as an atom, and a repository that ships no library has no class
                """,
                try await classes(),
                expected(classed + [("omicron", .atom), ("tau", .atom)])
            )
            var moved = Census.Laws.library(
                .atom,
                "omicron",
                commit: .invented(2),
                dependencies: [Census.Laws.slug("xi")],
                products: ["Omicron"],
                targets: ["Omicron"],
                types: ["Omicron"]
            )
            moved.class = nil
            _ = try await store.ingest(Case.fleet(others + [moved]))
            expect(
                "a class follows what a library takes in the newest run, also of a library that takes it",
                try await classes(),
                expected(classed + [("omicron", .composition), ("tau", .composition)])
            )
            return violations
        }
    }
#endif
