#if Refresh && Rules
    import Byte
    import Cardinal
    import Census
    import Census_Rules
    import Census_SQL
    import Census_Store
    import Census_Test_Support
    import Clock_Concurrency
    import Git
    import GitHub_API
    import GitHub_API_Identity
    import HTTP_Client
    import ISO_9075_3
    import JSON
    import Path
    import IETF_RFC_9110
    import SQL
    import SQLite
    import SQLite_SQL
    import Sweep
    import Synchronization
    import Tagged
    import Testing
    import Time

    @testable import Census_Inventory
    @testable import Census_Refresh

    @Suite struct `Census.Refresh Tests` {
        static func source(answering status: Int = 204) -> Census.Refresh.Source {
            .init(
                control: "stack",
                http: .answered { _ in .init(status: .init(status), headers: [], content: []) },
                token: "invented"
            )
        }

        static func refresh(over database: SQLite.Database) -> Census.Refresh {
            Census.Refresh(database: database, source: source(), clock: Clock.Test(), now: { .init(secondsSinceUnixEpoch: 1_800_000_000) }, say: { _ in })
        }

        struct Overrunning: ISO.`9075`.`3`.Database {
            let base: SQLite.Database
            let clock: Clock.Test

            nonisolated(nonsending) func read<Value, Thrown: Swift.Error>(
                _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
            ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
                try await base.read(body)
            }

            nonisolated(nonsending) func write<Value, Thrown: Swift.Error>(
                _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
            ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
                await clock.advance(by: .seconds(25))
                do { try await clock.sleep(for: .seconds(1)) } catch {}
                return try await base.write(body)
            }

            nonisolated(nonsending) func withRollback<Value, Thrown: Swift.Error>(
                _ body: sending (borrowing SQLite.Connection) throws(Thrown) -> sending Value
            ) async throws(ISO.`9075`.`3`.Failure<Thrown>) -> sending Value {
                try await base.withRollback(body)
            }
        }

        static var fleet: Census.Run.Reading {
            var reading = Census.Run.Reading.sound
            reading.revisions.removeAll { !$0.revision.repository.id.underlying.hasPrefix("stack/") }
            return reading
        }

        static func pushed(_ reading: Census.Run.Reading) -> [Census.Repository.ID: String] {
            Dictionary(reading.revisions.map { ($0.revision.repository.id, $0.revision.commit.rawValue) }, uniquingKeysWith: { first, _ in first })
        }

        static func place(_ repositories: [Census.Repository.ID], _ visibility: GitHub.API.Repository.Visibility = .public, on database: SQLite.Database) async throws {
            let slugs = repositories.compactMap { GitHub.API.Repository.Slug($0.underlying) }
            let statements: [(GitHub.API.Repository.Slug, Census.Repository.Statement)] = slugs.map { ($0, .init()) }
            let placed: [Census.Placement] = slugs.map { .init(repository: $0, visibility: visibility, archived: false) }
            _ = try await Census.Store(database).state(statements, placing: placed, at: .init(secondsSinceUnixEpoch: 1_795_000_000))
        }

        @Test func `a private repository stays in the run and is not named to who asks what is held`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Census.Refresh(
                database: database,
                source: .init(control: "rule-codes", http: .answered { _ in .init(status: .init(204), headers: [], content: []) }, token: "invented"),
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            try await Self.place(["rule-works/delivery"], on: database)
            try await Self.place(["rule-works/closed"], .private, on: database)
            await refresh.stand(for: ["rule-works/delivery"])
            for (name, reading) in [("delivery", "first"), ("closed", "second"), ("unplaced", "third"), ("delivery", "fourth")] {
                let facts = Census.Revision.Facts.invented(organization: "rule-works", name: .init(name), products: ["P"], targets: ["P"], types: ["P"])
                let document = Census.Run.Reading(name: reading, at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [facts])
                _ = try await refresh.received(Census.Inventory.Document.bytes(of: .init(document)))
            }
            #expect(Set(try await Census.Store(database).repositories()) == ["rule-works/closed", "rule-works/delivery"])
            #expect(Set(try await refresh.held().heads.keys) == ["rule-works/delivery"])
        }

        @Test func `a run a refresh stores leaves only the runs it keeps`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            for _ in 0..<3 {
                _ = try await Census.Refresh.store(.sound, carrying: false, within: nil, keeping: 2, on: database)
            }
            #expect(try await Census.Store(database).runs().map(\.id.underlying) == [2, 3])
        }

        @Test func `documents received are stored as runs that carry the others, until nothing has moved`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let reading = Self.fleet
            let pushed = Self.pushed(reading)
            #expect(pushed.count > 2)
            try await Self.place(Swift.Array(pushed.keys), on: database)
            #expect(Census.Refresh.Held.moved(among: pushed, beyond: try await refresh.held()).count == pushed.count)
            for part in Census.Run.Reading.parts(of: reading, holding: 2) {
                _ = try await refresh.received(Census.Inventory.Document.bytes(of: .init(part)))
            }
            let held = try await refresh.held()
            #expect(Census.Refresh.Held.moved(among: pushed, beyond: held) == [])
            #expect(try await Census.Store(database).runs().map(\.name) == [reading.name])
            #expect(Census.Refresh.Held(parsing: Array(JSON(held).serialize().utf8)) == held)
            #expect(Set(try await Census.Store(database).repositories()) == Set(pushed.keys))
            let whole = try SQLite.Database()
            try await Census.Store(whole).install()
            _ = try await Census.Store(whole).ingest(reading)
            #expect(try await Census.Store(database).tally() == Census.Store(whole).tally())
        }

        @Test func `a reading of a rule-interfaces and of a rule-works repository is stored, and another owner's is refused`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Census.Refresh(
                database: database,
                source: .init(control: "rule-codes", http: .answered { _ in .init(status: .init(204), headers: [], content: []) }, token: "invented"),
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            let interfaces = Census.Revision.Facts.invented(organization: "rule-interfaces", name: "amazon-s3", products: ["Amazon S3"], targets: ["Amazon S3"], types: ["Amazon"])
            let works = Census.Revision.Facts.invented(organization: "rule-works", name: "delivery", products: ["Delivery"], targets: ["Delivery"], types: ["Delivery"])
            for facts in [interfaces, works] {
                let reading = Census.Run.Reading(name: "fleet", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [facts])
                _ = try await refresh.received(Census.Inventory.Document.bytes(of: .init(reading)))
            }
            #expect(Set(try await Census.Store(database).repositories()) == ["rule-interfaces/amazon-s3", "rule-works/delivery"])
            let other = Census.Revision.Facts.invented(organization: "elsewhere", name: "delivery", products: ["Delivery"], targets: ["Delivery"], types: ["Delivery"])
            let reading = Census.Run.Reading(name: "fleet", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [other])
            await #expect(throws: Census.Refresh.Failure.refused("elsewhere/delivery is no repository of this census")) {
                try await refresh.received(Census.Inventory.Document.bytes(of: .init(reading)))
            }
        }

        @Test func `a reading at a named commit is kept beside the head, and refused where that commit is not the baseline stated`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Census.Refresh(
                database: database,
                source: .init(control: "rule-codes", http: .answered { _ in .init(status: .init(204), headers: [], content: []) }, token: "invented"),
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            #expect(try await refresh.held().owners == ["rule-codes", "rule-forks", "rule-interfaces", "rule-works"])
            let before = try #require(Git.Object.ID(rawValue: String(repeating: "a", count: 40)))
            let after = try #require(Git.Object.ID(rawValue: String(repeating: "b", count: 40)))
            func document(_ commit: Git.Object.ID, apart: Bool, types: [Census.Declaration.Path]) throws -> [Byte] {
                var facts = Census.Revision.Facts.invented(
                    organization: "rule-forks",
                    name: "outside",
                    commit: commit,
                    products: ["Outside"],
                    targets: ["Outside"],
                    types: types
                )
                facts.mentions = [.init(package: facts.packages[0].id, target: "Outside", file: try Path(validating: "Sources/Outside/Outside.swift"), name: "Outside", lines: [1])]
                let reading = Census.Run.Reading(name: "\(commit)", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [facts], apart: apart)
                return Census.Inventory.Document.bytes(of: .init(reading))
            }
            #expect(try Census.Inventory.Document(parsing: document(before, apart: true, types: [])).apart)
            #expect(try !Census.Inventory.Document(parsing: document(before, apart: false, types: [])).apart)
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.received(document(before, apart: true, types: ["Outside"])) }
            #expect(try await refresh.held().heads.isEmpty)

            let store = Census.Store(database)
            let slug = GitHub.API.Repository.Slug(owner: "rule-forks", name: "outside")
            _ = try await store.state(
                [(slug, .init(stating: .init(class: .fork, baselines: [.init(commit: before)])))],
                placing: [.init(repository: slug, visibility: .public, archived: false)],
                at: .init(secondsSinceUnixEpoch: 1_795_000_000)
            )
            _ = try await refresh.received(document(before, apart: true, types: ["Outside"]))
            #expect(try await refresh.held().heads.isEmpty)
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.received(document(after, apart: true, types: ["Outside"])) }
            _ = try await refresh.received(document(after, apart: false, types: ["Outside", "Added"]))
            _ = try await refresh.received(document(before, apart: true, types: ["Outside"]))
            #expect(try await refresh.held().heads == ["rule-forks/outside": after.description])
            let types = try await store.comparison(repository: "rule-forks/outside")?.measures.first { $0.metric == .types }
            #expect(types?.before == 1)
            #expect(types?.after == 2)

            func mentioning() async throws -> [Swift.String] {
                try await database.read { connection throws(ISO.`9075`.`3`.Error) -> [Swift.String] in
                    let revisions = try Census.Revision.Record.fetch.all(connection)
                    return try Census.Mention.Record.fetch.all(connection).compactMap { row in revisions.first { $0.id == row.revision }?.head }
                }
            }
            #expect(try await mentioning() == [after.description])
            _ = try await store.state(
                [(slug, .init(stating: .init(class: .fork, baselines: [.init(commit: after)])))],
                placing: [.init(repository: slug, visibility: .public, archived: false)],
                at: .init(secondsSinceUnixEpoch: 1_795_000_000)
            )
            _ = try await refresh.received(document(before, apart: false, types: ["Outside"]))
            #expect(try await mentioning() == [before.description])
        }

        func listed<Element>(_ elements: [Element]) -> [Swift.String] { elements.map { "\($0)" }.sorted() }

        @Test(arguments: Census.Laws.Case.all.filter { $0.rules == [.generalBody] || $0.rules == [.unlinkedParts] })
        func `the documents give every fact that was read, and what is judged from it is found in them too`(_ law: Census.Laws.Case) async throws {
            var revisions: [Census.Revision.Facts] = []
            for part in Census.Run.Reading.parts(of: law.reading, holding: 1) {
                let document = try Census.Inventory.Document(parsing: Census.Inventory.Document.bytes(of: .init(part)))
                let given = try Census.Run.Reading(document.tables, name: part.name, at: part.at)
                #expect(listed(given.revisions.flatMap(\.declarations)) == listed(part.revisions.flatMap(\.declarations)))
                #expect(listed(given.revisions.flatMap(\.members)) == listed(part.revisions.flatMap(\.members)))
                #expect(listed(given.revisions.flatMap(\.extensions)) == listed(part.revisions.flatMap(\.extensions)))
                #expect(listed(given.revisions.flatMap(\.uses)) == listed([Census.Member.Use](counted: part.revisions.flatMap(\.uses))))
                #expect(listed(given.revisions.flatMap(\.calls)) == listed([Census.Member.Call](counted: part.revisions.flatMap(\.calls))))
                #expect(listed(given.revisions.flatMap(\.references)) == listed([Census.Reference](counted: part.revisions.flatMap(\.references))))
                #expect(listed(given.resolved) == listed([Census.Reference.Resolved](counted: part.resolved)))
                revisions += given.revisions
            }
            for index in revisions.indices { revisions[index].class = law.reading.revisions[index].class }
            let received = Census.Laws.Case(
                law.law,
                .init(name: law.reading.name, at: law.reading.at, revisions: revisions),
                placing: law.placements,
                asking: law.rules,
                finds: law.expected,
                ordered: law.ordered
            )
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            #expect(try await Census.Laws.violations(of: received, on: database) == [])
        }

        @Test func `a repository cut into pieces is stored as the whole one is, and no run shows it before the rest`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            var reading = Self.fleet
            for index in reading.revisions.indices {
                reading.revisions[index].source = .init(content: "tree-\(index)", named: ["stack/below"], tested: ["stack/probe"])
            }
            try await Self.place(Swift.Array(Self.pushed(reading).keys), on: database)
            var cut = 0
            for part in Census.Run.Reading.parts(of: reading, holding: 1) {
                let documents = Census.Inventory.Document.documents(of: .init(part), holding: 64)
                let before = try await refresh.held().heads
                for document in documents.dropLast() {
                    cut += 1
                    let bytes = Census.Inventory.Document.bytes(of: document)
                    #expect(try Census.Inventory.Document(parsing: bytes).cut == document.cut)
                    _ = try await refresh.received(bytes)
                    _ = try await refresh.received(bytes)
                }
                #expect(try await refresh.held().heads == before)
                _ = try await refresh.received(Census.Inventory.Document.bytes(of: try #require(documents.last)))
            }
            #expect(cut > 1)
            for facts in reading.revisions {
                #expect(try await Census.Store(database).reading(of: facts.revision.repository.id)?.revisions.first?.source == facts.source)
            }
            let whole = try SQLite.Database()
            try await Census.Store(whole).install()
            _ = try await Census.Store(whole).ingest(reading)
            #expect(try await Census.Store(database).tally() == Census.Store(whole).tally())
            #expect(Census.Refresh.Held.moved(among: Self.pushed(reading), beyond: try await refresh.held()) == [])
        }

        @Test func `a repository whose document was refused for its size is sent in documents that are taken`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            var facts = Census.Revision.Facts.invented(organization: "rule-codes", name: "large", products: ["L"], targets: ["L"], types: ["L"])
            let package = try #require(facts.packages.first).id
            facts.references = (0..<80_000).map {
                .init(package: package, target: "L", from: "", member: "", written: .init(stringLiteral: "T\($0)\(Swift.String(repeating: "x", count: 1_000))"), position: .body, count: 1)
            }
            let reading = Census.Run.Reading(name: "large", at: .init(secondsSinceUnixEpoch: 1_795_000_000), revisions: [facts])
            let limit = try #require(Census.Refresh.Hook.limit(Census.Refresh.Hook.reading))
            let whole = Census.Inventory.Document(reading)
            #expect(Census.Inventory.Document.bytes(of: whole).count > 90_000_000 - 10_000_000)
            #expect(Census.Inventory.Document.bytes(of: whole).count > Int(clamping: limit))
            let documents = Census.Inventory.Document.documents(of: whole)
            #expect(documents.count > 2)
            for document in documents {
                let bytes = Census.Inventory.Document.bytes(of: document)
                #expect(bytes.count <= Int(clamping: limit))
                _ = try await refresh.received(bytes)
            }
            #expect(try await Census.Store(database).tally().references == 80_000)
        }

        @Test func `a piece whose store passes the limit is cancelled and rolled back`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let clock = Clock.Test()
            let late = Census.Refresh(
                database: Overrunning(base: database, clock: clock),
                source: Self.source(),
                clock: clock,
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            try await Self.place(Swift.Array(Self.pushed(Self.fleet).keys), on: database)
            let part = try #require(Census.Run.Reading.parts(of: Self.fleet, holding: 1).first)
            let documents = Census.Inventory.Document.documents(of: .init(part), holding: 64)
            #expect(documents.count > 2)
            await #expect(throws: Census.Refresh.Failure.database("the piece was not stored within 25.0 seconds: its store was cancelled and is rolled back")) {
                try await late.received(Census.Inventory.Document.bytes(of: documents[0]))
            }
            let refresh = Self.refresh(over: database)
            await #expect(throws: Census.Refresh.Failure.refused("the pieces before piece 2 are not held")) {
                try await refresh.received(Census.Inventory.Document.bytes(of: documents[1]))
            }
        }

        @Test func `a part holds no more facts than it may, unless one repository alone holds more`() {
            let reading = Census.Run.Reading.sound
            let one = Census.Run.Reading.parts(of: reading, holding: 100, facts: 1)
            let all = Census.Run.Reading.parts(of: reading, holding: 100, facts: 1_000_000)
            #expect(all.count == 1)
            #expect(one.count > 1)
            #expect(one.flatMap(\.revisions) == reading.revisions)
        }

        @Test func `a document keeps its rows as the bytes that came, and a row is read when it is asked`() throws {
            let bytes = Census.Inventory.Document.bytes(of: .init(Self.fleet))
            let document = try Census.Inventory.Document(parsing: bytes)
            for table in Census.Inventory.Table.allCases {
                guard case .written = document.tables.rows[table] else {
                    Issue.record("\(table) was read before its rows were asked")
                    continue
                }
            }
            #expect(Census.Inventory.Document.bytes(of: document) == bytes)
        }

        @Test(arguments: [
            (#""types":[{"id":1},]"#, "a comma without a row"), (#""types":[{"id":1} {"id":2}]"#, "rows without a comma"),
            (#""types":[{"id":tru}]"#, "a word that is no value"), (#""types":{}"#, "a table that is no array"), (#""types":[]} {"#, "text after the document"),
        ])
        func `a document that is not well formed is refused`(_ member: String, _ fault: Comment) {
            #expect(throws: Census.Inventory.Error.self, fault) {
                let document = try Census.Inventory.Document(parsing: [Byte](utf8: "{\"reader\":1,\(member)}"))
                _ = try Census.Run.Reading(document.tables, name: "invented", at: .init(secondsSinceUnixEpoch: 0))
            }
        }

        @Test func `a document waits unread while another is stored`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            // SAFETY: a lock, because the task's end is noted in a defer, which cannot await an actor.
            let answered = Mutex(false)
            await refresh.enter()
            let received = Task {
                defer { answered.withLock { $0 = true } }
                return try await refresh.received([Byte](utf8: "not json"))
            }
            while await refresh.waiting.isEmpty, !answered.withLock({ $0 }) { await Task.yield() }
            #expect(!answered.withLock { $0 })
            await refresh.leave()
            await #expect(throws: Census.Refresh.Failure.self) { try await received.value }
            #expect(await !refresh.storing)
        }

        @Test func `documents that name no reading are a run each, each carrying the others`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let reading = Self.fleet
            let parts = Census.Run.Reading.parts(of: reading, holding: 2)
            var runs: Set<Census.Run.ID> = []
            for part in parts {
                let document = Census.Inventory.Document(reader: Census.Revision.Facts.version, tables: .init(part))
                runs.insert(try await refresh.received(Census.Inventory.Document.bytes(of: document)).run)
            }
            #expect(runs.count == parts.count)
            #expect(Set(try await Census.Store(database).repositories()) == Set(Self.pushed(reading).keys))
        }

        @Test func `a document sent twice is stored once`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let reading = Self.fleet
            let parts = Census.Run.Reading.parts(of: reading, holding: 2)
            for part in parts + parts {
                _ = try await refresh.received(Census.Inventory.Document.bytes(of: .init(part)))
            }
            let whole = try SQLite.Database()
            try await Census.Store(whole).install()
            _ = try await Census.Store(whole).ingest(reading)
            #expect(try await Census.Store(database).runs().count == 1)
            #expect(try await Census.Store(database).tally() == Census.Store(whole).tally())
            #expect(Set(try await Census.Store(database).repositories()) == Set(Self.pushed(reading).keys))
        }

        @Test func `a document not stored within the deadline stores nothing`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Census.Refresh(
                database: database,
                source: Self.source(),
                deadline: .zero,
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            await #expect(throws: Census.Refresh.Failure.self) {
                try await refresh.received(Census.Inventory.Document.bytes(of: .init(Self.fleet)))
            }
            #expect(try await Census.Store(database).runs().isEmpty)
            #expect(try await Census.Store(database).tally() == Census.Tally())
        }

        @Test func `a document is stored underived, and its run is derived after the answer`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let stored = try await Census.Refresh.store(Self.fleet, joining: .latest, within: nil, keeping: 100, on: database)
            #expect(try await database.read { connection in try Census.Query.Derived(stored.run).run(connection) } == false)
            let refresh = Census.Refresh(
                database: database,
                source: Self.source(),
                settling: .zero,
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            let other = Census.Run.Reading(name: "other", at: Self.fleet.at, revisions: Array(Self.fleet.revisions.prefix(1)))
            let ingestion = try await refresh.received(Census.Inventory.Document.bytes(of: .init(other)))
            await refresh.deriving?.value
            #expect(try await database.read { connection in try Census.Query.Derived(ingestion.run).run(connection) })
            let derived = try await Census.Rules(database).work(in: ingestion.run)
            try await database.write { connection in try Census.Query.Clearing().run(connection) }
            let live = try await Census.Rules(database).work(in: ingestion.run)
            #expect(derived.judged.findings == live.judged.findings)
            #expect(derived.heights == live.heights)
        }

        @Test func `a cancelled store is rolled back`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            await #expect(throws: ISO.`9075`.`3`.Error.self) {
                try await withThrowingTaskGroup(of: Census.Run.Ingestion.self) { group in
                    group.cancelAll()
                    group.addTask {
                        try await Census.Refresh.store(Self.fleet, joining: .latest, within: nil, keeping: 100, on: database)
                    }
                    return try await group.next()
                }
            }
            #expect(try await Census.Store(database).runs().isEmpty)
        }

        @Test func `a repository pushed since is the only one that moved`() async throws {
            let held = Census.Refresh.Held(reader: 3, heads: ["stack/alpha": "a", "stack/beta": "b"])
            let pushed: [Census.Repository.ID: String] = ["Stack/Alpha": "a", "stack/beta": "c", "stack/gamma": "d"]
            #expect(Census.Refresh.Held.moved(among: pushed, beyond: held) == ["stack/beta", "stack/gamma"])
        }

        @Test func `the heads rule writes give each head and each description that is not empty`() throws {
            let file = #"[{"name":"alpha","owner":"stack","sha":"a","description":"First"},{"name":"beta","owner":"stack","sha":"b","description":""}]"#
            let pushed = try #require(Census.Refresh.Held.pushed(parsing: Array(file.utf8)))
            #expect(pushed.heads == ["stack/alpha": "a", "stack/beta": "b"])
            #expect(pushed.descriptions == ["stack/alpha": "First"])
            #expect(Census.Refresh.Held.pushed(parsing: Array(#"{"stack/alpha":"a"}"#.utf8)) == nil)
        }

        @Test func `a document of another reader, of another fleet or of no reading is not stored`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let other = Census.Inventory.Document(reader: .init(Census.Revision.Facts.version.underlying + 1), tables: .init(Self.fleet))
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.received(Census.Inventory.Document.bytes(of: other)) }
            let elsewhere = Census.Run.Reading(
                name: "elsewhere",
                at: .init(secondsSinceUnixEpoch: 1_795_000_000),
                revisions: [.invented(organization: "invented", name: "alpha", class: .atom, products: ["Alpha"], targets: ["Alpha"], types: [])]
            )
            await #expect(throws: Census.Refresh.Failure.self) {
                try await refresh.received(Census.Inventory.Document.bytes(of: .init(elsewhere)))
            }
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.received([Byte](utf8: "not json")) }
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.received([Byte](utf8: #"{"reader":\#(Census.Revision.Facts.version.underlying)}"#)) }
            #expect(try await Census.Store(database).runs().isEmpty)
        }

        static func bytes(
            _ platform: String,
            run: String,
            finished: String = "2026-01-02T04:05:06Z",
            results: [Sweep::Sweep.Result],
            lint: [Sweep::Sweep.Lint] = [],
            allocations: [Sweep::Sweep.Allocations] = [],
            hops: [Sweep::Sweep.Hops] = []
        ) -> [UInt8] {
            let header = Sweep::Sweep.Header(
                platform: platform,
                run: run,
                started: "",
                finished: finished,
                partial: false,
                scope: "whole",
                tested: [],
                rule: "",
                swift: "",
                image: "",
                jobs: [],
                counts: [:],
                heads: [:],
                parts: []
            )
            return Array(Sweep::Sweep.Record(header: header, results: results, lint: lint, allocations: allocations, hops: hops).json.serialize().utf8)
        }

        static func record(_ name: String, finished: String = "2026-01-02T04:05:06Z") -> [UInt8] {
            bytes(
                "macos",
                run: "https://invented.example/runs/1",
                finished: finished,
                results: [.init(name: name, owner: "stack", sha: .invented(10), state: .red, detail: "its tests fail", part: "macos-1")]
            )
        }

        @Test func `a sweep's record is kept as checks of the control organization's repositories`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.swept(Self.record("alpha")) == .init(checks: 1, lint: 0, results: 1))
            #expect(await refresh.deriving != nil, "a sweep's results have the standings computed again")
            let checks = try await Census.Store(database).checks()
            #expect(checks.map(\.repository) == ["stack/alpha"])
            #expect(checks.map(\.kind) == [.macos])
            #expect(checks.map(\.state) == [.red])
            #expect(try await refresh.swept(Self.record("alpha", finished: "2026-01-01T00:00:00Z")) == .init(checks: 0, lint: 0))
            #expect(try await Census.Store(database).runs().isEmpty)
        }

        static func harness(_ name: String, verdict: String, started: String = "2026-01-02T04:05:06Z") -> [UInt8] {
            Array(
                #"""
                {"tool": "fix", "run": "https://invented.example/runs/2", "rule": "r", "started": "\#(started)",
                 "repositories": [{"owner": "stack", "name": "\#(name)", "sha": "000000000000000000000000000000000000000a",
                                   "verdict": "\#(verdict)", "reason": "built and tested", "before": 12, "after": 6}]}
                """#.utf8
            )
        }

        @Test func `a harness record names its tool and its run`() throws {
            let harness = try Census.Harness(parsing: Self.harness("alpha", verdict: "kept"), organization: "stack")
            #expect(harness.tool == "fix")
            #expect(harness.run == "https://invented.example/runs/2")
        }

        @Test func `a harness record keeps the latest result of each repository and tool`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.harnessed(Self.harness("alpha", verdict: "kept")) == 1)
            #expect(try await refresh.harnessed(Self.harness("alpha", verdict: "discarded", started: "2026-01-01T00:00:00Z")) == 0)
            let results = try await Census.Store(database).harness()
            #expect(results.map(\.repository) == ["stack/alpha"])
            #expect(results.map(\.verdict) == ["kept"])
            #expect(results.map(\.before) == [12])
            #expect(results.map(\.after) == [6])
            #expect(try await refresh.harnessed(Self.harness("private", verdict: "kept")) == 1)
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.harnessed(Array(#"{"run": "r"}"#.utf8)) }
        }

        static func interface(_ repository: String, tag: String? = nil) -> [UInt8] {
            Array(
                #"""
                {\#(tag.map { "\"tag\": \"\($0)\", " } ?? "")"repository": "\#(repository)", "sha": "000000000000000000000000000000000000000a", "platform": "linux",
                 "run": "https://invented.example/runs/3", "started": "2026-01-02T04:05:06Z",
                 "modules": [{"module": "Alpha", "symbols": [
                   {"kind": "struct", "name": "Alpha", "declaration": "struct Alpha", "conformances": ["Swift.Sendable"]},
                   {"kind": "method", "name": "Alpha.run()", "declaration": "func run()", "conformances": []}]}]}
                """#.utf8
            )
        }

        @Test func `an interface record is kept as the repository's interface`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.interfaced(Self.interface("stack/alpha")) == 2)
            let interface = try #require(try await Census.Store(database).interface(repository: "stack/alpha"))
            #expect(interface.symbols.map(\.name) == ["Alpha", "Alpha.run()"])
            #expect(interface.symbols.map(\.conformances) == [["Swift.Sendable"], []])
            #expect(interface.platform == "linux")
            #expect(try await refresh.interfaced(Self.interface("stack/private")) == 2)
            #expect(try await refresh.interfaced(Self.interface("stack/alpha", tag: "0.1.0")) == 2)
            let readiness = try await Census.Store(database).readiness(of: ["stack/alpha", "stack/private"])
            #expect(readiness.map(\.tag?.name) == ["0.1.0", nil])
            #expect(try await Census.Store(database).changes(of: "stack/alpha") == [])
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.interfaced(Array(#"{"repository": "stack/alpha"}"#.utf8)) }
        }

        static func report(_ repository: String, _ lines: String) -> [UInt8] {
            Array(
                #"""
                {"repository": "\#(repository)", "sha": "000000000000000000000000000000000000000b", "platform": "linux",
                 "run": "https://invented.example/runs/4", "started": "2026-01-02T04:05:06Z", "lines": [\#(lines)]}
                """#.utf8
            )
        }

        static let coverage = """
            {"target": "Alpha", "function": "Alpha.run()", "file": "Sources/Alpha/Alpha.swift", "line": 3, "count": 2, "state": "executed"},
            {"target": "Alpha", "function": "Alpha.stop()", "file": "Sources/Alpha/Alpha.swift", "line": 9, "count": 0, "state": "never executed"},
            {"target": "Alpha", "declaration": "Alpha.metal", "state": "absent"},
            {"package": "alpha", "state": "red", "functions": 2, "executed": 1, "never executed": 1, "absent": 1,
             "lines": 12, "lines executed": 8, "tests passed": true}
            """

        static let conformances = """
            {"target": "Alpha", "type": "Alpha", "conformance": "Sendable", "state": "declared", "frozen": false, "generic": false, "finding": "declared and inferred"},
            {"target": "Alpha", "type": "Alpha", "conformance": "Hashable", "state": "missing", "frozen": false, "generic": false, "finding": "possible and missing"},
            {"target": "Alpha", "type": "Alpha.Pack", "state": "unknown", "message": "a type on its path has a value generic or a pack"},
            {"package": "alpha", "state": "red", "types": 2, "possible and missing": 1, "declared and inferred": 1, "unknown": 1, "absent": 0}
            """

        static let unused = """
            {"module": "Alpha", "symbol": "Alpha", "kind": "struct", "word": "Alpha", "state": "used", "dependents": ["stack/beta"]},
            {"module": "Alpha", "symbol": "Alpha.stop()", "kind": "method", "word": "stop", "state": "unused", "dependents": []},
            {"package": "alpha", "dependents": ["stack/beta"], "symbols": 2, "unused symbols": 1, "names": 2, "unused names": 1}
            """

        static let tests = """
            {"declaration":"Alpha.run()","kind":"example","state":"unmet","rule":"J1","file":"Sources/Alpha/Alpha.swift","line":3,"place":"Tests/Alpha Tests/Alpha Tests.swift","test":null},
            {"declaration":"Alpha.stop()","kind":"example","state":"met","rule":null,"file":"Sources/Alpha/Alpha.swift","line":9,"place":"Tests/Alpha Tests/Alpha Tests.swift","test":"stops"},
            {"state":"body","name":"stops","file":"Tests/Alpha Tests/Alpha Tests.swift","line":4,"body":"2eace0b1"},
            {"declarations":2,"met":1,"elsewhere":0,"unmet":1,"obligations":2,"tests":2,"strays":0}
            """

        static let growth = """
            {"target":"Alpha","lines":151},
            {"commit":"000000000000000000000000000000000000000b","parents":["000000000000000000000000000000000000000a"],"targets":["Alpha"],"issues":[{"issue":"stack/alpha#4","state":"closed"}]},
            {"commit":"000000000000000000000000000000000000000a","parents":[],"targets":["Alpha"],"issues":[]},
            {"package":"alpha","targets":1,"commits":2,"judged":true,"allowance":50}
            """

        static let generatedCoverage = """
            {"target": "Alpha", "function": "Alpha.run()", "file": "Sources/Alpha/Alpha.swift", "line": 3, "count": 2, "state": "executed"},
            {"target": "Alpha", "function": "Alpha.stop()", "file": "Sources/Alpha/Alpha.swift", "line": 9, "count": 0, "state": "never executed"},
            {"target": "Alpha", "function": "Alpha.Table.row", "file": "Sources/Alpha/Generated/Table.swift", "line": 1, "count": 0, "state": "never executed"},
            {"target": "Alpha", "function": "Alpha.Table.column", "file": "Sources/Alpha/Generated/Table.swift", "line": 2, "count": 0, "state": "never executed"},
            {"package": "alpha", "state": "red", "functions": 4, "executed": 1, "never executed": 3, "absent": 0,
             "lines": 12, "lines executed": 8, "tests passed": true}
            """

        @Test func `a function in a generated file is skipped and a hand-written one is counted`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.covered(Self.report("stack/alpha", Self.generatedCoverage)) == 2)
            let coverage = try #require(try await Census.Store(database).coverage(repository: "stack/alpha"))
            #expect((coverage.executed, coverage.never, coverage.generated) == (1, 1, 2))
            #expect(coverage.functions.map(\.name) == ["Alpha.run()", "Alpha.stop()"])
            #expect(coverage.json["generated"] == .number(2))
            #expect(coverage.executed + coverage.never == 2)
        }

        @Test func `a coverage record is kept as the repository's coverage`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.covered(Self.report("stack/alpha", Self.coverage)) == 3)
            let coverage = try #require(try await Census.Store(database).coverage(repository: "stack/alpha"))
            #expect(coverage.state == .red)
            #expect(coverage.functions.map(\.state) == [.executed, .never, .absent])
            #expect(coverage.functions.map(\.name) == ["Alpha.run()", "Alpha.stop()", "Alpha.metal"])
            #expect((coverage.lines.total, coverage.lines.executed, coverage.passed) == (12, 8, true))
            #expect(coverage.never == 1)
            #expect(try await refresh.covered(Self.report("stack/private", Self.coverage)) == 3)
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.covered(Self.report("stack/alpha", "")) }
        }

        @Test func `a conformances record is kept as the repository's conformances`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.conformed(Self.report("stack/alpha", Self.conformances)) == 3)
            let conformances = try #require(try await Census.Store(database).conformances(repository: "stack/alpha"))
            #expect(conformances.state == .red)
            #expect(conformances.types == 2)
            #expect(conformances.findings.map(\.conformance) == ["Sendable", "Hashable"])
            #expect(conformances.unknown == 1)
            #expect(conformances.answers.last?.conformance.isEmpty == true)
            #expect(try await refresh.conformed(Self.report("stack/private", Self.conformances)) == 3)
        }

        @Test func `a comparison of tests is kept as a count of each rule and the bodies`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.tested(Self.report("stack/alpha", Self.tests)) == 1)
            let held = try #require(try await Census.Store(database).tests(repository: "stack/alpha"))
            #expect(held.heads.map(\.counts) == [[.init(rule: .met, findings: 1), .init(rule: .paired, findings: 0), .init(rule: .snapshot, findings: 0)]])
            #expect(held.copies.isEmpty)
        }

        @Test func `a comparison of tests without its last line is refused`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let cut = Self.tests.split(separator: "\n").dropLast().joined(separator: "\n").dropLast()
            await #expect(throws: Census.Refresh.Failure.self) { try await Self.refresh(over: database).tested(Self.report("stack/alpha", String(cut))) }
        }

        @Test func `a record of growth is compared with the count held before it`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            _ = try await Census.Store(database).record(
                Census.Growth(
                    repository: "stack/alpha",
                    head: .invented(0xa),
                    run: "https://invented.example/runs/3",
                    at: .init(secondsSinceUnixEpoch: 1_000),
                    isJudged: true,
                    allowance: 50,
                    targets: [.init(name: "Alpha", lines: 100)],
                    commits: []
                )
            )
            let check = try await Self.refresh(over: database).grown(Self.report("stack/alpha", Self.growth))
            #expect(check.state == .red)
            #expect(check.detail.hasPrefix("Alpha grew from 100 to 151 lines, more than 50 (commit 000000000000 names the closed issue stack/alpha#4). "))
        }

        @Test func `a record of growth that does not say what a target may grow is refused`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let cut = Self.growth.replacing(#","allowance":50"#, with: "")
            await #expect(throws: Census.Refresh.Failure.self) { try await Self.refresh(over: database).grown(Self.report("stack/alpha", cut)) }
        }

        @Test func `a posted replay is judged and kept as the repository's replay check`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let document =
                #"{"repository":"stack/alpha","sha":"000000000000000000000000000000000000000b","run":"https://invented.example/commit/b","resident":[52428800,104857600,125829120,146800640,167772160],"running":0}"#
            let check = try await Self.refresh(over: database).replayed(Array(document.utf8))
            #expect(check.kind == .replay)
            #expect(check.state == .red)
            #expect(check.at == .init(secondsSinceUnixEpoch: 1_800_000_000))
            await #expect(throws: Census.Refresh.Failure.self) {
                try await Self.refresh(over: database).replayed(Array(document.replacing(#","running":0"#, with: "").utf8))
            }
        }

        static let requests = """
            {"target":"Alpha Server","growth":"GET /all","size":1024,"small":10,"large":40,"small bytes":60000,"large bytes":240000},
            {"target":"Alpha Server","unmeasured":"tool write","reason":"it changes the store"},
            {"memory":1000000,"requests at once":10}
            """

        @Test func `a record of a server's requests is kept with the budget of a request`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            #expect(try await Self.refresh(over: database).requested(Self.report("stack/alpha", Self.requests)) == 2)
            let held = try await Census.Store(database).allocations(repository: "stack/alpha")
            #expect(held.requests.map(\.budget) == [100_000])
            #expect(held.requests.map(\.exceeds) == [true])
            #expect(held.requests.map(\.grows) == [.superlinear])
            #expect(held.unmade.map(\.declaration) == ["tool write"])
        }

        @Test(arguments: [(#""requests at once":10"#, #""requests at once":0"#), (#""memory":1000000,"#, ""), (#""large bytes":240000"#, #""other":1"#)])
        func `a record of requests without a budget or a number is refused`(part: String, instead: String) async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let cut = Self.requests.replacing(part, with: instead)
            await #expect(throws: Census.Refresh.Failure.self) { try await Self.refresh(over: database).requested(Self.report("stack/alpha", cut)) }
        }

        static let speed = """
            {"repository":"stack/fork","sha":"000000000000000000000000000000000000000b","upstream":"https://invented.example/original","matches":"1.0.0",\
            "baseline":"000000000000000000000000000000000000000a","platform":"macos","load":"tests","seconds":9,\
            "measures":[{"suite":"Coding","metric":"allocations","before":10,"after":25}],"unmeasured":[{"suite":"Other","reason":"the time was up"}],\
            "run":"https://invented.example/runs/9","started":"2026-12-24T12:00:00Z"}
            """

        @Test func `a fork's speed is kept beside its original's`() async throws {
            let database = try SQLite.Database()
            let store = Census.Store(database)
            try await store.install()
            let slug = try #require(GitHub.API.Repository.Slug("stack/fork"))
            _ = try await store.state(
                [(slug, .init(stating: .init(class: .fork, baselines: [.init(commit: .invented(0xa))])))],
                placing: [.init(repository: slug, visibility: .public, archived: false)],
                at: .init(secondsSinceUnixEpoch: 1)
            )
            #expect(try await Self.refresh(over: database).sped(Array(Self.speed.utf8)) == 1)
            let row = try #require(try await store.comparison(repository: "stack/fork")?.measures.first)
            #expect(row.platform == .macos)
            #expect(row.suite == "Coding")
            #expect(row.load?.isWeak == true)
            #expect(row.factor == .init(thousandths: 2_500))
            #expect(row.reached == .init(thousandths: 2_500))
            #expect(row.head == .invented(0xb))
        }

        @Test(arguments: [
            (#""before":10,"#, ""), (#""load":"tests""#, #""load":"guess""#), (#""metric":"allocations""#, #""metric":"files""#), (#""platform":"macos","#, ""),
            (#""baseline":"000000000000000000000000000000000000000a","#, ""),
        ])
        func `a record of speed that lacks a side, or names no load, metric, platform or baseline, is refused`(part: String, instead: String) async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let cut = Self.speed.replacing(part, with: instead)
            await #expect(throws: Census.Refresh.Failure.self) { try await Self.refresh(over: database).sped(Array(cut.utf8)) }
        }

        @Test func `an unused record is kept as the repository's unused names`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.unused(Self.report("stack/alpha", Self.unused)) == 2)
            let unused = try #require(try await Census.Store(database).unused(repository: "stack/alpha"))
            #expect(unused.dependents == ["stack/beta"])
            #expect(unused.unused.map(\.name) == ["Alpha.stop()"])
            #expect(unused.names.unused == ["stop"])
            #expect(try await refresh.unused(Self.report("stack/private", Self.unused)) == 2)
        }

        static func large(_ count: Int, named: String = "stack", late: [Sweep::Sweep.Hops] = []) -> [UInt8] {
            func check(_ n: Int) -> Sweep::Sweep.Check { .init(name: "r\(n)", owner: named, sha: .invented(UInt(n + 1)), state: .green, detail: "") }
            var results = (0..<count).map { n in
                Sweep::Sweep.Result(
                    name: "r\(n)",
                    owner: named,
                    sha: .invented(UInt(n + 1)),
                    state: n % 3 == 0 ? .red : .green,
                    detail: "d",
                    part: "linux-1",
                    testing: Cardinal(UInt(n))
                )
            }
            results.append(.init(name: "r0", owner: named, sha: .invented(1), state: .green, detail: "again", part: "linux-1", testing: 7))
            let lint = (0..<count).map { n in
                let findings = Cardinal(UInt(n % 4))
                return Sweep::Sweep.Lint.read(
                    .init(
                        name: "r\(n)",
                        owner: named,
                        sha: .invented(UInt(n + 1)),
                        measured: true,
                        source: 0,
                        findings: ["swiftlint": findings],
                        notes: [:],
                        rules: [.init(tool: "swiftlint", rule: "line_length", severity: "warning", findings: findings)],
                        tools: [],
                        unmeasured: 0,
                        reason: "",
                        package: 0,
                        first: "",
                        seconds: 1,
                        sites: nil
                    )
                )
            }
            let allocations = (0..<count).filter { $0 % 10 == 0 }.map { n in
                Sweep::Sweep.Allocations(
                    name: "r\(n)",
                    owner: named,
                    sha: .invented(UInt(n + 1)),
                    state: .green,
                    detail: "",
                    lines: [.count(.init(target: "T", call: "T.f()", count: 1, expected: 1, verdict: "held", written: "generated"))]
                )
            }
            let hops = (0..<count).filter { $0 % 7 == 0 }.map { n in
                Sweep::Sweep.Hops(check: check(n), key: "", counts: .init(functions: 9, switches: 3, spawns: 1, unknown: 2, neither: 3))
            }
            return bytes("linux", run: "https://invented.example/runs/large", results: results, lint: lint, allocations: allocations, hops: late + hops)
        }

        @Test func `a sweep read part by part leaves what the whole sweep leaves`() async throws {
            let bytes = Self.large(250)
            let streamed = try SQLite.Database()
            let whole = try SQLite.Database()
            try await Census.Store(streamed).install()
            try await Census.Store(whole).install()
            let recorded = try await Self.refresh(over: streamed).swept(bytes)
            let sweep = try Census.Sweep(parsing: bytes, organization: "stack")
            #expect(try await Census.Store(whole).record(sweep) == recorded)
            #expect(recorded.results == 250)
            for store in [Census.Store(streamed), Census.Store(whole)] {
                #expect(try await store.results(repository: "stack/r0").map(\.testSeconds) == [7])
            }
            let a = Census.Store(streamed)
            let b = Census.Store(whole)
            #expect(try await a.checks() == b.checks())
            #expect(try await a.lint() == b.lint())
            #expect(try await a.counts() == b.counts())
            #expect(try await a.sweeps().map(\.results) == [251])
            #expect(try await a.sweeps().map(\.red) == b.sweeps().map(\.red))
            #expect(try await a.signals() == b.signals())
            #expect(try await a.results(repository: "stack/r249") == b.results(repository: "stack/r249"))
            #expect(try await a.days(repository: "stack/r3") == b.days(repository: "stack/r3"))
        }

        @Test func `a sweep that names a repository of another owner writes nothing, however late it is named`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let bytes = Self.large(150, late: [.init(check: .init(name: "x", owner: "elsewhere", sha: .invented(10), state: .notrun, detail: ""), key: "")])
            await #expect(throws: Census.Refresh.Failure.refused("elsewhere/x is no repository of this census")) {
                try await Self.refresh(over: database).swept(bytes)
            }
            #expect(try await Census.Store(database).checks().isEmpty)
            #expect(try await Census.Store(database).sweeps().isEmpty)
        }

        @Test func `a sweep leaves out a repository that moved to an owner the census does not hold, however late it is named`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            try await Self.place(["stack/r140"], on: database)
            _ = try await Census.Store(database).state(
                [(GitHub.API.Repository.Slug, Census.Repository.Statement)](),
                renaming: [.init(of: try #require(.init("stack/r140")), to: try #require(.init("elsewhere/r140")))],
                at: .init(secondsSinceUnixEpoch: 1_796_000_000)
            )
            let refresh = Self.refresh(over: database)
            let recorded = try await refresh.swept(Self.large(150))
            #expect(recorded.left == ["stack/r140"])
            #expect(recorded.results == 149)
            let store = Census.Store(database)
            #expect(try await store.checks().allSatisfy { $0.repository != "stack/r140" && $0.repository != "elsewhere/r140" })
            #expect(try await store.lint().allSatisfy { $0.repository != "stack/r140" && $0.repository != "elsewhere/r140" })
            #expect(try await store.counts().allSatisfy { $0.repository != "elsewhere/r140" })
            #expect(try await store.results(repository: "elsewhere/r140").isEmpty)
            #expect(try await store.results(repository: "stack/r149").count == 1)
            let direct = Self.large(150, late: [.init(check: .init(name: "r140", owner: "elsewhere", sha: .invented(10), state: .notrun, detail: ""), key: "")])
            await #expect(throws: Census.Refresh.Failure.refused("elsewhere/r140 is no repository of this census")) {
                try await refresh.swept(direct)
            }
        }

        @Test func `a sweep that names a private repository is recorded like any other, and no sweep is not`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            #expect(try await refresh.swept(Self.record("private")) == .init(checks: 1, lint: 0, results: 1))
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.swept(Array("not json".utf8)) }
            await #expect(throws: Census.Refresh.Failure.self) {
                try await refresh.swept(Self.bytes("solaris", run: "r", results: []))
            }
            #expect(try await Census.Store(database).checks().map(\.repository) == ["stack/private"])
        }

        static func plan(_ names: [String], run: String = "https://github.com/stack/.github/actions/runs/123") -> [UInt8] {
            let tests = names.map { "\"\($0)\"" }.joined(separator: ",")
            let owners = names.map { "\"\($0)\":\"stack\"" }.joined(separator: ",")
            return Array(
                #"""
                {"kind":"linux","run":"\#(run)","started":"2026-12-11T17:19:04Z","owners":{\#(owners)},"parts":[{"id":"linux-1","tested":[\#(tests)]}]}
                """#.utf8
            )
        }

        static func posting(_ body: [UInt8], to target: IETF.RFC.`9110`.Target?, with token: String) throws -> Census.Refresh.Request {
            let headers: IETF.RFC.`9110`.Message.Headers = [.init(name: .authorization, value: try .init("Bearer \(token)"))]
            return .init(method: .post, target: try #require(target), headers: headers, content: body.map { Byte(bitPattern: $0) })
        }

        @Test func `a sweep's plan is kept until its record arrives`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let plan = try await refresh.planned(Self.plan(["absorption", "byte"]))
            #expect(plan.kind == .linux)
            #expect(plan.parts == [.init(id: "linux-1", repositories: ["stack/absorption", "stack/byte"])])
            #expect(try await Census.Sweep.Plan.running(since: .init(secondsSinceUnixEpoch: 0), in: database) == [plan])
        }

        @Test func `a document that is no plan is not kept`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            await #expect(throws: Census.Refresh.Failure.self) { try await refresh.planned(Array("not json".utf8)) }
            await #expect(throws: Census.Refresh.Failure.self) {
                try await refresh.planned(Array(#"{"kind": "linux", "run": "r", "started": "yesterday"}"#.utf8))
            }
            #expect(try await Census.Sweep.Plan.running(since: .init(secondsSinceUnixEpoch: 0), in: database).isEmpty)
        }

        @Test(arguments: [99 as Swift.UInt, 100])
        func `a database at its bound takes nothing more`(_ used: Swift.UInt) async throws {
            let status = used < 100 ? IETF.RFC.`9110`.Status.created : .init(507)
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Census.Refresh(
                database: database,
                source: Self.source(),
                within: .init(bound: 100, used: { Cardinal(used) }, reclaim: { _ in }),
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            let signed = try Self.posting(Self.plan(["absorption"]), to: Census.Refresh.Hook.plans, with: Tokens.sweep)
            #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == status)
            let held = try await Census.Sweep.Plan.running(since: .init(secondsSinceUnixEpoch: 0), in: database)
            #expect(held.isEmpty == (status != .created))
        }

        final class Space: Sendable {
            let used = Mutex<Swift.UInt>(100)
            let reclaims = Mutex(0)
        }

        @Test func `a database filled to its bound again within the hour makes room again, and then takes the same document`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let space = Space()
            let room = Census.Refresh.Room(bound: 100) {
                Cardinal(space.used.withLock { $0 })
            } reclaim: { _ in
                space.reclaims.withLock { $0 += 1 }
                space.used.withLock { $0 = 10 }
            }
            let refresh = Census.Refresh(
                database: database,
                source: Self.source(),
                within: room,
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            let signed = try Self.posting(Self.plan(["absorption"]), to: Census.Refresh.Hook.plans, with: Tokens.sweep)
            #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == .init(507))
            await refresh.reclaiming?.value
            #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == .created)
            space.used.withLock { $0 = 100 }
            #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == .init(507))
            await refresh.reclaiming?.value
            #expect(space.reclaims.withLock { $0 } == 2)
            #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == .created)
        }

        @Test func `a database that no room could be made in is not reclaimed again within the hour`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let space = Space()
            let room = Census.Refresh.Room(bound: 100) {
                Cardinal(space.used.withLock { $0 })
            } reclaim: { _ in
                space.reclaims.withLock { $0 += 1 }
            }
            let refresh = Census.Refresh(
                database: database,
                source: Self.source(),
                within: room,
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            let signed = try Self.posting(Self.plan(["absorption"]), to: Census.Refresh.Hook.plans, with: Tokens.sweep)
            for _ in 0..<3 {
                #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == .init(507))
                await refresh.reclaiming?.value
            }
            #expect(space.reclaims.withLock { $0 } == 1)
        }

        @Test func `a database at three quarters of its bound makes room while it still takes documents`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let space = Space()
            space.used.withLock { $0 = 75 }
            let room = Census.Refresh.Room(bound: 100) {
                Cardinal(space.used.withLock { $0 })
            } reclaim: { _ in
                space.reclaims.withLock { $0 += 1 }
            }
            let refresh = Census.Refresh(
                database: database,
                source: Self.source(),
                within: room,
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            let signed = try Self.posting(Self.plan(["absorption"]), to: Census.Refresh.Hook.plans, with: Tokens.sweep)
            #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == .created)
            await refresh.reclaiming?.value
            #expect(space.reclaims.withLock { $0 } == 1)
        }

        @Test func `a database whose size is not known takes nothing`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Census.Refresh(
                database: database,
                source: Self.source(),
                within: .init(bound: 100, used: { nil }, reclaim: { _ in }),
                clock: ContinuousClock(),
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) },
                say: { _ in }
            )
            let signed = try Self.posting(Self.plan(["absorption"]), to: Census.Refresh.Hook.plans, with: Tokens.sweep)
            #expect(await refresh.answer(signed, from: Tokens.workflows(), signed: nil)?.status == .serviceUnavailable)
        }

        @Test func `the plans hook keeps a plan sent with a workflow's token, and refuses another token`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let (woken, wake) = AsyncStream<Void>.makeStream()
            let body = Self.plan(["absorption", "byte"])
            let refused = [
                "a wrong repository": Tokens.repository,
                "a wrong owner": Tokens.owner,
                "a wrong workflow": Tokens.workflow,
                "a wrong branch": Tokens.branch,
                "a wrong audience": Tokens.audience,
                "a bad signature": Tokens.forged,
                "no token": "invented",
            ]
            for (name, token) in refused {
                let forged = try Self.posting(body, to: Census.Refresh.Hook.plans, with: token)
                let answer = await refresh.answer(forged, from: Tokens.workflows(), signed: "secret", onIngested: { wake.yield() })
                #expect(answer?.status == .unauthorized, "\(name)")
            }
            let former = try Self.signing(body, to: Census.Refresh.Hook.plans)
            #expect(await refresh.answer(former, from: Tokens.workflows(), signed: "secret")?.status == .unauthorized)
            #expect(await refresh.answer(former, from: nil, signed: "secret")?.status == .notFound)
            #expect(try await Census.Sweep.Plan.running(since: .init(secondsSinceUnixEpoch: 0), in: database).isEmpty)
            let signed = try Self.posting(body, to: Census.Refresh.Hook.plans, with: Tokens.sweep)
            let answer = await refresh.answer(signed, from: Tokens.workflows(), signed: nil, onIngested: { wake.yield() })
            #expect(answer?.status == .created)
            #expect(answer?.content == Census.Refresh.json(.created, .object([("parts", .number(1)), ("repositories", .number(2))])).content)
            wake.finish()
            var wakes = 0
            for await _ in woken { wakes += 1 }
            #expect(wakes == 1)
            #expect(try await Census.Sweep.Plan.running(since: .init(secondsSinceUnixEpoch: 0), in: database).count == 1)
        }

        @Test func `a document is refused for a while when GitHub's keys cannot be read`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let keys = GitHub.API.Workflow.Identity.Keys(
                over: .answered { _ in .init(status: .notFound, headers: [], content: []) },
                now: { .init(secondsSinceUnixEpoch: 1_800_000_000) }
            )
            let sent = try Self.posting(Self.plan(["absorption"]), to: Census.Refresh.Hook.plans, with: Tokens.sweep)
            #expect(await refresh.answer(sent, from: .init(keys: keys, audience: "https://census.example", senders: [.fleet(of: "stack")]), signed: nil)?.status == .serviceUnavailable)
        }

        static func signing(_ body: [UInt8], to target: IETF.RFC.`9110`.Target?) throws -> Census.Refresh.Request {
            let signature = Census.Refresh.Hook.signature(of: body, secret: "secret")
            return .init(
                method: .post,
                target: try #require(target),
                headers: [.init(name: .init(unchecked: Census.Refresh.Hook.signature), value: try .init(signature))],
                content: body.map { Byte(bitPattern: $0) }
            )
        }

        @Test func `a replay is signed with the secret, a listing with the secret or a token, and any other document needs a token`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let body = Array("not json".utf8)
            for route in Census.Refresh.Hook.Route.allCases {
                let token = await refresh.answer(try Self.posting(body, to: route.target, with: Tokens.sweep), from: Tokens.workflows(), signed: "secret")
                #expect(token?.status == (route == .replays ? .unauthorized : .badRequest), "\(route)")
                let signature = await refresh.answer(try Self.signing(body, to: route.target), from: Tokens.workflows(), signed: "secret")
                #expect(signature?.status == (route == .replays || route == .placements ? .badRequest : .unauthorized), "\(route)")
                let without = await refresh.answer(try Self.signing(body, to: route.target), from: nil, signed: nil)
                #expect(without?.status == .notFound, "\(route)")
            }
        }

        @Test func `a sender's token is taken for its kinds of document alone, from its workflow on its branch`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let refresh = Self.refresh(over: database)
            let body = Array("not json".utf8)
            func status(_ route: Census.Refresh.Hook.Route, _ token: String) async throws -> IETF.RFC.`9110`.Status? {
                await refresh.answer(try Self.posting(body, to: route.target, with: token), from: Tokens.workflows(), signed: "secret")?.status
            }
            for route in Census.Refresh.Hook.Route.allCases {
                #expect(try await status(route, Tokens.runner) == (route == .readings || route == .sweeps ? .badRequest : .unauthorized), "\(route)")
                #expect(try await status(route, Tokens.runnerWorkflow) == .unauthorized, "\(route)")
                #expect(try await status(route, Tokens.runnerBranch) == .unauthorized, "\(route)")
            }
        }

        @Test func `a reading sent with another sender's token is stored`() async throws {
            let database = try SQLite.Database()
            try await Census.Store(database).install()
            let reading = Self.fleet
            try await Self.place(reading.revisions.map(\.revision.repository.id), on: database)
            let body = Census.Inventory.Document.bytes(of: .init(reading)).map(\.bitPattern)
            let sent = try Self.posting(body, to: Census.Refresh.Hook.readings, with: Tokens.runner)
            #expect(await Self.refresh(over: database).answer(sent, from: Tokens.workflows(), signed: nil)?.status == .created)
        }

        static func summary(_ id: Swift.Int, _ name: Swift.String, archived: Bool = false, disabled: Bool = false, visibility: Swift.String = "public") -> Swift.String {
            #"{"id":\#(id),"name":"\#(name)","archived":\#(archived),"disabled":\#(disabled),"fork":false,"visibility":"\#(visibility)"}"#
        }

        @Test func `the fleet is each repository of its owners once, public or private, without the archived and the disabled`() async throws {
            let source = Census.Refresh.Source(
                control: "stack",
                owners: [],
                http: .answered { request in
                    let target = request.target.reference ?? ""
                    if target.hasSuffix("/orgs/stack/repos?type=all&per_page=100&page=1") {
                        let body = "[\(Self.summary(1, "alpha")),\(Self.summary(2, "beta", archived: true)),\(Self.summary(3, "gamma", visibility: "private"))]"
                        let link = #"<https://api.github.com/organizations/9/repos?type=all&per_page=100&page=2>; rel="next""#
                        let field = IETF.RFC.`9110`.Field(name: .init(unchecked: "Link"), value: .init(unchecked: link))
                        return .init(status: .init(200), headers: [field], content: [Byte](utf8: body))
                    }
                    if target.hasSuffix("/orgs/stack/repos?type=all&per_page=100&page=2") {
                        let body = "[\(Self.summary(1, "alpha")),\(Self.summary(4, "delta", disabled: true)),\(Self.summary(5, "epsilon"))]"
                        return .init(status: .init(200), headers: [], content: [Byte](utf8: body))
                    }
                    return .init(status: .init(404), headers: [], content: [Byte](utf8: #"{"message":"Not Found"}"#))
                },
                token: "invented"
            )
            #expect(try await Census.Refresh.listing(source).map(\.description) == ["stack/alpha", "stack/gamma", "stack/epsilon"])
        }

        @Test func `the reader is started by one request GitHub answers with 204`() async throws {
            try await Census.Refresh.start(Self.source())
            await #expect(throws: Census.Refresh.Failure.start("GitHub answered 404")) { try await Census.Refresh.start(Self.source(answering: 404)) }
        }

        final class Sent: Sendable {
            let dispatches = Mutex<Int>(0)
        }

        static func refresh(listing runs: String, sent: Sent) throws -> Census.Refresh {
            let source = Census.Refresh.Source(
                control: "stack",
                http: .answered { request in
                    guard request.method == .post else { return .init(status: .init(200), headers: [], content: [Byte](utf8: runs)) }
                    sent.dispatches.withLock { $0 += 1 }
                    return .init(status: .init(204), headers: [], content: [])
                },
                token: "invented"
            )
            return Census.Refresh(database: try SQLite.Database(), source: source, clock: ContinuousClock(), now: { .init(secondsSinceUnixEpoch: 1_800_000_000) }, say: { _ in })
        }

        @Test func `the reader is not started again while a run of it waits, and is started while one only goes`() async throws {
            let waiting = Sent()
            await (try Self.refresh(listing: #"{"workflow_runs": [{"id": 1, "status": "in_progress"}, {"id": 2, "status": "queued"}]}"#, sent: waiting)).start()
            #expect(waiting.dispatches.withLock { $0 } == 0)
            let going = Sent()
            await (try Self.refresh(listing: #"{"workflow_runs": [{"id": 1, "status": "in_progress"}, {"id": 2, "status": "completed"}]}"#, sent: going)).start()
            #expect(going.dispatches.withLock { $0 } == 1)
            let unknown = Sent()
            await (try Self.refresh(listing: "no list", sent: unknown)).start()
            #expect(unknown.dispatches.withLock { $0 } == 1)
        }
    }
#endif
