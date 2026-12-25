#if Store && Rules
    public import Census
    import Census_SQL
    import Census_Store
    import GitHub_API
    public import ISO_9075_3
    import SQL
    import SQL_Migrations
    import Tagged
    import Time

    extension Census.Laws {
        public static func noticed<Database: ISO.`9075`.`3`.Database>(
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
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
            let stated = Census.Repository.Statement(class: .standard, role: "kept")
            var seconds: Swift.Int64 = 10
            func placed(
                _ name: Swift.String,
                _ id: Swift.Int,
                _ visibility: GitHub.API.Repository.Visibility = .public,
                archived: Swift.Bool = false,
                stating statement: Census.Repository.Statement = .init()
            ) -> Census.Placement {
                let parts = name.split(separator: "/").map(Swift.String.init)
                return .init(repository: .init(owner: .init(parts[0]), name: .init(parts[1])), visibility: visibility, archived: archived, description: "Invented.", statement: statement, id: id)
            }
            func event(
                _ action: GitHub.API.Webhook.Repository.Action,
                _ placement: Census.Placement,
                from former: Swift.String? = nil
            ) -> GitHub.API.Webhook.Repository {
                .init(
                    action: action,
                    id: .init(Swift.UInt64(placement.id ?? 0)),
                    slug: placement.repository,
                    visibility: placement.visibility,
                    archived: placement.archived,
                    description: placement.description,
                    former: former.flatMap { .init($0) }
                )
            }
            @discardableResult
            func notice(_ event: GitHub.API.Webhook.Repository, _ answer: Census.Placement.Answer) async throws(ISO.`9075`.`3`.Error) -> Swift.Bool {
                seconds += 10
                let noticed = try await store.notice(event, answered: answer, owners: [organization, "sister"], at: .init(secondsSinceUnixEpoch: seconds))
                return noticed == .success(true)
            }
            func held(_ id: Swift.Int) async throws(ISO.`9075`.`3`.Error) -> [Census.Placement] { try await store.placements().filter { $0.id == id } }
            func shown(_ id: Swift.Int) async throws(ISO.`9075`.`3`.Error) -> [Census.Placement] {
                try await store.placements(showing: [.public]).filter { $0.id == id }
            }
            func reason(_ id: Swift.Int) async throws(ISO.`9075`.`3`.Error) -> [Swift.String?] {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) in
                    try Census.Placement.Departure.where { $0.id.eq(id) }.select { $0.reason }.fetch.all(connection, maximum: 2)
                }
            }
            func list(_ placements: [Census.Placement], at: Swift.Int64) async throws(ISO.`9075`.`3`.Error) {
                _ = try await store.place(
                    .init(owners: [organization, "sister"], placements: placements, at: .init(secondsSinceUnixEpoch: at), complete: true, public: true)
                )
            }
            let home = organization.underlying

            let alpha = placed("\(home)/alpha", 1)
            expect("a repository created is placed", try await notice(event(.created, alpha), .found(alpha)), true)
            expect("nothing is stated of a new repository but what GitHub says", try await held(1), [alpha])
            expect("the same event again changes nothing", try await notice(event(.created, alpha), .found(alpha)), false)
            expect("and leaves what was there", try await held(1), [alpha])
            _ = try await store.state([(alpha.repository, stated)], at: .init(secondsSinceUnixEpoch: seconds))
            for (action, archived) in [(GitHub.API.Webhook.Repository.Action.archived, true), (.unarchived, false)] {
                let now = placed("\(home)/alpha", 1, archived: archived)
                try await notice(event(action, now), .found(now))
                expect("a repository \(action) keeps its statement", try await held(1), [placed("\(home)/alpha", 1, archived: archived, stating: stated)])
            }
            let closed = placed("\(home)/alpha", 1, .private)
            try await notice(event(.privatized, closed), .found(closed))
            expect("a repository made private is held as private", try await held(1), [placed("\(home)/alpha", 1, .private, stating: stated)])
            expect("a repository made private is shown to nobody", try await shown(1), [])
            expect("a repository made private did not leave", try await reason(1), [])
            try await notice(event(.publicized, alpha), .found(closed))
            expect("an event that says public is not believed where GitHub answers private", try await shown(1), [])
            try await notice(event(.publicized, alpha), .found(alpha))
            expect("a repository made public is shown with its statement", try await shown(1), [placed("\(home)/alpha", 1, stating: stated)])

            var renamed = stated
            renamed.former = ["\(home)/alpha"]
            let beta = placed("\(home)/beta", 1)
            try await notice(event(.renamed, beta, from: "\(home)/alpha"), .found(beta))
            expect("a repository renamed keeps its statement", try await held(1), [placed("\(home)/beta", 1, stating: renamed)])
            try await notice(event(.created, alpha), .found(beta))
            expect("a creation that arrives after the rename changes nothing", try await held(1), [placed("\(home)/beta", 1, stating: renamed)])
            renamed.former.insert("\(home)/beta", at: 0)
            let sister = placed("sister/beta", 1)
            try await notice(event(.transferred, sister, from: "\(home)/beta"), .found(sister))
            expect("a repository transferred to an owner census holds keeps its statement", Swift.Set(try await held(1).flatMap(\.statement.former)), Swift.Set(renamed.former))
            expect("and is held at that owner alone", try await held(1).map(\.repository), [sister.repository])
            let outside = placed("elsewhere/beta", 1)
            try await notice(event(.transferred, outside, from: "sister/beta"), .found(outside))
            expect("a repository transferred away is held no more", try await held(1), [])
            expect("a repository transferred away left as transferred", try await reason(1), ["transferred"])
            try await notice(event(.transferred, alpha, from: "elsewhere/beta"), .found(alpha))
            expect("a repository that comes back has its statement again", try await held(1).map(\.statement.role), ["kept"])
            expect("a repository that comes back has not left", try await reason(1), [])

            let gamma = placed("\(home)/gamma", 2)
            try await notice(event(.renamed, gamma, from: "\(home)/old-gamma"), .found(gamma))
            expect("a rename that arrives before the creation places the repository", try await held(2), [gamma])
            try await notice(event(.created, placed("\(home)/old-gamma", 2)), .found(gamma))
            expect("and its creation then changes nothing", try await store.placements().map(\.repository).filter { $0.name.underlying.hasSuffix("gamma") }, [gamma.repository])

            try await notice(event(.deleted, gamma), .found(gamma))
            expect("a deletion is not believed while GitHub answers for the repository", try await held(2), [gamma])
            try await notice(event(.deleted, gamma), .unknown)
            expect("nor where GitHub could not be asked", try await held(2), [gamma])
            try await notice(event(.deleted, gamma), .missing)
            expect("a repository deleted is held no more", try await held(2), [])
            expect("a repository deleted left as deleted", try await reason(2), ["deleted"])
            try await notice(event(.deleted, gamma), .missing)
            expect("a deletion that arrives twice is one", try await reason(2), ["deleted"])
            try await notice(event(.created, placed("\(home)/gamma", 2, .private)), .missing)
            expect("a creation that arrives after the deletion does not bring the repository back", try await held(2), [])
            let again = placed("\(home)/gamma", 3)
            try await notice(event(.created, again), .found(again))
            expect("another repository with the name of a deleted one takes over nothing", try await held(3), [again])

            let delta = placed("\(home)/delta", 4, .private)
            try await notice(event(.created, delta), .missing)
            expect("a private repository the token may not read is placed as its event says, and not as deleted", try await held(4), [delta])
            expect("it is shown to nobody", try await shown(4), [])
            let echo = placed("\(home)/echo", 4, .private)
            try await notice(event(.renamed, echo, from: "\(home)/delta"), .missing)
            expect("one that is renamed has its new name", try await held(4).map(\.repository), [echo.repository])
            try await notice(event(.renamed, echo, from: "\(home)/delta"), .missing)
            expect("and has it when the event arrives twice", try await held(4).map(\.repository), [echo.repository])
            try await notice(event(.archived, again), .missing)
            expect("a public repository GitHub no longer shows is private, not deleted", try await held(3).map(\.visibility), [.private])
            expect("it did not leave", try await reason(3), [])
            try await notice(event(.publicized, again), .found(again))
            try await notice(event(.privatized, placed("\(home)/gamma", 3, .private)), .unknown)
            expect("a repository made private is hidden also where GitHub could not be asked", try await shown(3), [])
            try await notice(event("invented", again), .found(again))
            expect("an action census does not know is a sign like any other", try await shown(3), [again])

            let stranger = placed("elsewhere/zeta", 9)
            expect("an event of another owner changes nothing", try await notice(event(.created, stranger), .found(stranger)), false)
            expect("and places nothing", try await held(9), [])

            let hidden = placed("\(home)/gamma", 3, .private)
            try await notice(event(.privatized, hidden), .found(hidden))
            let late = placed("\(home)/late", 5)
            try await notice(event(.created, late), .found(late))
            try await notice(event(.deleted, placed("\(home)/alpha", 1)), .missing)
            try await list([alpha, again], at: seconds - 25)
            expect("a listing read before a repository was made private does not show it", try await shown(3), [])
            expect("a listing read before a repository was created does not remove it", try await held(5), [late])
            expect("a listing read before a repository was deleted does not bring it back", try await held(1), [])
            try await list([again, late], at: seconds + 1)
            expect("a later listing is believed", try await shown(3), [again])
            return violations
        }
    }
#endif
