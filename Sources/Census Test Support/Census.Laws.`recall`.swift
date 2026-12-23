#if Store && Rules
    import Cardinal
    public import Census
    public import Census_Store
    public import ISO_9075_Call_Level_Interface
    import Tagged
    import Time

    extension Census.Laws {
        public static func recall<Database: ISO.`9075`.Database>(
            of store: Census.Store<Database>
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            func listed<Element>(_ elements: [Element]) -> [String] { elements.map { "\($0)" }.sorted() }
            let reading = Census.Run.Reading.recalled(at: .init(secondsSinceUnixEpoch: 1_800_000_000))
            _ = try await store.ingest(reading)
            guard let read = reading.revisions.first else { return violations }
            guard let back = try await store.reading(of: read.revision.repository.id), let held = back.revisions.first else {
                return violations + [.init(law: "a stored revision is read back", expected: "the revision", actual: "nothing")]
            }
            expect("a revision read back is the one stored", held.revision, read.revision)
            expect("a revision read back states its class", held.`class`, read.`class`)
            expect("a revision read back states its description", held.description, read.description)
            expect("every package is read back", listed(held.packages), listed(read.packages))
            expect("every package dependency is read back", listed(held.dependencies), listed(read.dependencies))
            expect("every product is read back", listed(held.products), listed(read.products))
            expect("every target is read back", listed(held.targets), listed(read.targets))
            expect("every trait is read back", listed(held.traits), listed(read.traits))
            expect("every target dependency is read back", listed(held.requirements), listed(read.requirements))
            expect("every import is read back", listed(held.imports), listed(read.imports))
            expect("every mention is read back", listed(held.mentions), listed(read.mentions))
            expect("every lock is read back", listed(held.locks), listed(read.locks))
            expect("every failure is read back", listed(held.failures), listed(read.failures))
            expect("every declaration is read back, at every access level", listed(held.declarations), listed(read.declarations))
            expect("every member is read back, at every access level", listed(held.members), listed(read.members))
            expect("every extension is read back", listed(held.extensions), listed(read.extensions))
            expect("every member use is read back", listed(held.uses), listed([Census.Member.Use](counted: read.uses)))
            expect("every call is read back", listed(held.calls), listed([Census.Member.Call](counted: read.calls)))
            expect("every written reference is read back", listed(held.references), listed([Census.Reference](counted: read.references)))
            expect(
                "every resolved reference is read back",
                listed(back.resolved),
                listed([Census.Reference.Resolved](counted: reading.resolved))
            )

            var later = reading
            let dirtied = Census.Revision(repository: read.revision.repository, commit: read.revision.commit, dirty: true)
            later.revisions = [.init(revision: dirtied, packages: read.packages)]
            later.resolved = []
            _ = try await store.ingest(later)
            try await store.prune(keeping: 1, holding: 0)
            expect("pruning removes the facts of a revision with it", try await store.tally(), Census.Tally(later))
            return violations
        }
    }
#endif
