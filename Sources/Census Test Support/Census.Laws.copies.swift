#if Store
    import Census
    import Census_Rules
    import Census_Store
    import ISO_9075_Call_Level_Interface
    import SQL
    import Tagged

    extension Census.Laws {
        static func copies<Database: ISO.`9075`.Database>(
            of store: Census.Store<Database>,
            on database: Database
        ) async throws(ISO.`9075`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let sound = Census.Run.Reading.sound
            let fleet = Census.Run.Reading(name: "copies", at: sound.at, revisions: sound.revisions)
            _ = try await store.ingest(fleet)
            let one = try await store.tally()
            expect("a run that holds another fleet takes the place of the one before", one, Census.Tally(fleet))
            for version in 1...3 {
                try await database.write { connection throws(ISO.`9075`.Error) in
                    for facts in fleet.revisions { try Census.Query.Outdating(facts.revision.repository.id).run(connection) }
                }
                for revision in fleet.revisions {
                    let part = Census.Run.Reading(name: "copies read by version \(version)", at: fleet.at, revisions: [revision])
                    let stored = try await store.ingest(part, joining: .latest)
                    expect("version \(version) of the reader reads a repository again", stored.stored, 1)
                    let held = try await store.tally()
                    expect("no more than one copy is held while version \(version) reads", held.revisions, one.revisions)
                }
                expect("one copy is held once version \(version) has read the fleet", try await store.tally(), one)
            }
            return violations
        }
    }
#endif
