#if Store && Rules
    public import Census
    import Census_Store
    import GitHub
    public import ISO_9075_Call_Level_Interface
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        /// A listing that names every public repository of its owners hides the one it leaves out.
        public static func publicity<Database: ISO.`9075`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: Swift.String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            do throws(SQL.Migrator<Database>.Error) {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            func placed(
                _ slug: GitHub.Repository.Slug,
                _ visibility: GitHub.Repository.Visibility = .public,
                stating statement: Census.Repository.Statement = .init()
            ) -> Census.Placement {
                .init(repository: slug, visibility: visibility, archived: false, description: "Invented.", statement: statement)
            }
            func list(_ placements: [Census.Placement], at seconds: Swift.Int64, public: Swift.Bool) async throws(ISO.`9075`.Error) {
                _ = try await store.place(
                    .init(
                        owners: [organization, "elsewhere"],
                        placements: placements,
                        at: .init(secondsSinceUnixEpoch: seconds),
                        complete: false,
                        public: `public`
                    )
                )
            }
            let alpha = slug("alpha")
            let beta = slug("beta")
            let other = GitHub.Repository.Slug(owner: "elsewhere", name: "other")
            let stated = Census.Repository.Statement(class: .atom, role: "kept")
            let all = [placed(other), placed(alpha, stating: stated), placed(beta)]
            try await list(all, at: 1, public: true)
            expect("a public listing places what it lists", try await store.placements(), all)
            try await list([placed(other), placed(beta)], at: 2, public: false)
            expect("a listing that does not name every public repository hides none", try await store.placements(), all)
            let hidden = [placed(other), placed(alpha, .private, stating: stated), placed(beta)]
            try await list([placed(beta)], at: 3, public: true)
            expect("a repository that leaves the public listing is private and keeps its statement; an owner with an empty part keeps its rows", try await store.placements(), hidden)
            try await list([], at: 4, public: true)
            expect("an empty public listing changes nothing", try await store.placements(), hidden)
            try await list([placed(other), placed(alpha), placed(beta)], at: 5, public: true)
            expect("a repository listed again is public again, with its statement", try await store.placements(), all)
            return violations
        }
    }
#endif
