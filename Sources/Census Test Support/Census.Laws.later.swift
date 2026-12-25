#if Store && Rules
    public import Census
    import Census_Rules
    import Census_Store
    import GitHub_API
    public import ISO_9075_3
    import Tagged
    import Time

    extension Census.Laws {
        public static func later<Database: ISO.`9075`.`3`.Database>(on database: Database) async throws(ISO.`9075`.`3`.Error) -> [Violation] {
            var violations: [Violation] = []
            func expect<Value: Equatable>(_ law: String, _ actual: Value, _ expected: Value) {
                if actual != expected { violations.append(.init(law: law, expected: "\(expected)", actual: "\(actual)")) }
            }
            let store = Census.Store(database)
            do {
                try await store.install()
            } catch {
                return [.init(law: "the schema installs", expected: "no error", actual: "\(error)")]
            }
            let rules = Census.Rules(database)
            func at(_ seconds: Int64) -> Time.Instant { .init(secondsSinceUnixEpoch: seconds) }
            func link(_ document: Int, _ relation: Census.RFC.Relation, _ later: Int) -> Census.RFC.Link {
                .init(document: .init(document), relation: relation, later: .init(later))
            }
            func findings() async throws(ISO.`9075`.`3`.Error) -> [String] {
                _ = try await store.derive()
                return try await rules.findings(of: Census.Rule.documents).map { "\($0.rule): \($0.package.underlying): \($0.detail)" }
            }
            func reading() async throws(ISO.`9075`.`3`.Error) -> [String] {
                try await rules.reading(of: Census.Rule.documents, hiding: ["stack/ietf-rfc-7"]).map(\.description)
            }

            let names = ["ietf-rfc-1", "ietf-rfc-2", "ietf-rfc-3", "ietf-rfc-4", "ietf-rfc-7", "ietf-rfc", "pair"]
            let slugs = names.map { GitHub.API.Repository.Slug(owner: "stack", name: .init($0)) }
            _ = try await store.place(
                .init(
                    owners: ["stack"],
                    placements: slugs.map { .init(repository: $0, visibility: .public, archived: false, statement: .init(class: .standard)) },
                    at: at(100),
                    complete: true
                )
            )
            let revisions = names.map { Census.Revision.Facts.invented(organization: "stack", name: .init($0), products: ["P"], targets: ["P"], types: ["P"]) }
            _ = try await store.ingest(.init(name: "documents", at: at(100), revisions: revisions))

            expect("with no index read, no package has a finding", try await findings(), [])
            expect(
                "with no index read, the rules say so",
                try await reading(),
                Census.Rule.documents.map { "\($0): not read; 4 not read: the RFC Editor's index was not read" }
            )
            expect("no index held has no date", try await store.indexed(), nil)

            let links = [
                link(1, .replaced, 11), link(2, .changed, 12), link(2, .changed, 13), link(3, .replaced, 11), link(3, .changed, 12), link(9, .changed, 13),
            ]
            expect("the first index is new", try await store.record(Census.RFC.Index(links: links, at: at(86_400))), true)
            let found = [
                "replaced document: stack/ietf-rfc-1: RFC 1 was replaced by RFC 11",
                "replaced document: stack/ietf-rfc-3: RFC 3 was replaced by RFC 11 and changed by RFC 12",
                "changed document: stack/ietf-rfc-2: RFC 2 was changed by RFC 12, RFC 13",
            ]
            expect("replaced, changed and both have one finding for each package, and neither has none", try await findings(), found)
            expect(
                "the rules say what they read and when, and name no hidden package",
                try await reading(),
                Census.Rule.documents.map { "\($0): read 4 by the RFC Editor's index of 1970-01-02" }
            )
            expect("the same index again changes its date alone", try await store.record(Census.RFC.Index(links: links.reversed(), at: at(172_800))), false)
            expect("the date of the index is the last", try await store.indexed(), at(172_800))
            expect("the findings stay", try await findings(), found)

            func state(_ slug: GitHub.API.Repository.Slug, _ answers: [Census.RFC.Answer]) async throws(ISO.`9075`.`3`.Error) {
                let change = Census.Repository.Statement.Change(.init(later: answers), naming: [.later])
                _ = try await store.state([(slug, change)], at: at(200))
            }
            let stays = Census.RFC.Answer(document: .init(11), follows: false, reason: "Peers still speak it.")
            let follows = Census.RFC.Answer(document: .init(12), follows: true, reason: "The change is in.")
            try await state(slugs[0], [stays])
            try await state(slugs[1], [follows])
            try await state(slugs[2], [stays])
            expect(
                "an answer ends the finding for its document alone",
                try await findings(),
                [
                    "changed document: stack/ietf-rfc-2: RFC 2 was changed by RFC 13",
                    "changed document: stack/ietf-rfc-3: RFC 3 was changed by RFC 12",
                ]
            )
            expect("the answers are held", try await store.placements(repository: .init("stack/ietf-rfc-1")).map(\.statement.later), [[stays]])

            _ = try await store.record(Census.RFC.Index(links: links + [link(11, .replaced, 21)], at: at(259_200)))
            expect(
                "an answer misses the document that replaced the one it names",
                try await findings(),
                [
                    "replaced document: stack/ietf-rfc-1: RFC 1 was replaced by RFC 21 (which replaced RFC 11)",
                    "replaced document: stack/ietf-rfc-3: RFC 3 was replaced by RFC 21 (which replaced RFC 11) and changed by RFC 12",
                    "changed document: stack/ietf-rfc-2: RFC 2 was changed by RFC 13",
                ]
            )
            return violations
        }
    }
#endif
