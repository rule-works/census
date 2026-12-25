#if Store
    public import Cardinal
    public import Census
    import Census_Rules
    import Census_Schema
    import Census_SQL
    import Git
    public import GitHub_API
    public import ISO_9075_3
    public import SQL
    import SQL_Macros
    public import SQL_Migrations
    public import Tagged
    public import Time

    extension Census {
        @frozen public struct Store<Database: ISO.`9075`.`3`.Database>: Sendable {
            public let database: Database

            public init(_ database: Database) {
                self.database = database
            }
        }
    }

    extension Census.Store {
        static var batch: Int { 500 }

        public func install() async throws(SQL.Migrator<Database>.Error) {
            try await Census_Schema::Census_Schema.migrator(for: Database.self).migrate(database)
        }

        public func ingest(_ reading: Census.Run.Reading) async throws(ISO.`9075`.`3`.Error) -> Census.Run.Ingestion {
            try await Self.write(self, Census.Query.Ingesting(reading))
        }

        public func piece(_ reading: Census.Run.Reading, number: Swift.Int) async throws(ISO.`9075`.`3`.Error) -> Swift.Bool {
            try await Self.write(self, Census.Query.Piecing(reading, piece: number))
        }

        public func reading(of repository: Census.Repository.ID, in run: Census.Run.ID? = nil) async throws(ISO.`9075`.`3`.Error) -> Census.Run.Reading? {
            try await Self.read(self, Census.Query.Recalling(repository, in: run))
        }

        public func runs() async throws(ISO.`9075`.`3`.Error) -> [Census.Run] {
            try await Self.read(self, Census.Query.Runs())
        }

        public func newest() async throws(ISO.`9075`.`3`.Error) -> Census.Run? {
            try await Self.read(self, Census.Query.Newest())
        }

        public func tally() async throws(ISO.`9075`.`3`.Error) -> Census.Tally {
            try await Self.read(self, Census.Query.Tally())
        }

        public func prune(keeping count: Cardinal) async throws(ISO.`9075`.`3`.Error) {
            try await Self.write(self, Census.Query.Trimming(keeping: count))
        }

        public func ingest(
            carrying reading: Census.Run.Reading,
            within fleet: Swift.Set<Census.Repository.ID>? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Run.Ingestion {
            try await Self.write(self, Census.Query.Carrying(reading, within: fleet))
        }

        public func ingest(
            _ reading: Census.Run.Reading,
            joining: Census.Run.Joining,
            within fleet: Swift.Set<Census.Repository.ID>? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Run.Ingestion {
            try await Self.write(self, Census.Query.Joining(reading, joining: joining, within: fleet))
        }

        public func heads() async throws(ISO.`9075`.`3`.Error) -> [Census.Repository.ID: Swift.String] {
            try await Self.read(self, Census.Query.Heads())
        }

        public func repositories(
            in run: Census.Run.ID? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Repository.ID] {
            try await Self.read(self, Census.Query.Repositories(in: run, showing: visibilities))
        }
    }

    extension Census.Store {
        static func read<Transaction: SQL::SQL.Transaction>(
            _ store: Self,
            _ transaction: Transaction
        ) async throws(ISO.`9075`.`3`.Error) -> Transaction.Value where Transaction.Failure == ISO.`9075`.`3`.Error {
            try await store.database.read { connection throws(ISO.`9075`.`3`.Error) -> Transaction.Value in try transaction.run(connection) }
        }

        static func write<Transaction: SQL::SQL.Transaction>(
            _ store: Self,
            _ transaction: Transaction
        ) async throws(ISO.`9075`.`3`.Error) -> Transaction.Value where Transaction.Failure == ISO.`9075`.`3`.Error {
            try await store.database.write { connection throws(ISO.`9075`.`3`.Error) -> Transaction.Value in try transaction.run(connection) }
        }
    }

    extension Census.Store {
        public func checks(
            repository: Census.Repository.ID? = nil,
            kind: Census.Check.Kind? = nil,
            state: Census.Check.State? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
            current isCurrent: Swift.Bool = false,
            controls: Census.Controls = .made
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Check] {
            let asked = Census.Pages.Checks.Input(repository: repository, kind: kind, state: state)
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Check] in
                try Census.Check.newest(asked, on: connection, showing: visibilities, current: isCurrent, controls: controls)
            }
        }

        public func lint(
            repository: Census.Repository.ID? = nil,
            tool: Census.Lint.Tool? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
            current isCurrent: Swift.Bool = false
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Lint] {
            try await Self.read(self, Census.Query.Lints(repository: repository, tool: tool, visibilities: visibilities, isCurrent: isCurrent))
        }

        public func compiled(repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> [Census.Measure] {
            try await database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Measure] in
                try Census.Measure.Record.all.of(repository, metric: .compile).current()
                    .order { ($0.platform, $0.suite) }
                    .fetch.all(connection, maximum: Census.Bound.fleet)
                    .compactMap(Census.read)
            }
        }

        public func age(_ question: Census.Age.Question) async throws(ISO.`9075`.`3`.Error) -> Census.Age {
            try await Self.read(self, Census.Query.Dating(question: question))
        }

        public func record(_ interface: Census.Interface) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Interfacing(interface))
        }

        public func record(_ interface: Census.Interface, as tag: Swift.String) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Tagging(interface, as: tag))
        }

        public func interface(repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> Census.Interface? {
            try await Self.read(self, Census.Query.Interface(repository: repository))
        }

        public func changes(of repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> [Census.Interface.Change]? {
            try await Self.read(self, Census.Query.Shifting(repository: repository))
        }

        public func record(_ harness: Census.Harness) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Harnessing(harness))
        }

        public func harness(
            repository: Census.Repository.ID? = nil,
            tool: Swift.String? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Harness.Result] {
            try await Self.read(self, Census.Query.Harness(repository: repository, tool: tool, visibilities: visibilities))
        }

        public func loosenings(
            repository: Census.Repository.ID? = nil,
            limit: Cardinal = Census.Loosening.listed,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Loosening] {
            try await Self.read(self, Census.Query.Loosenings(repository: repository, limit: limit, visibilities: visibilities))
        }

        public func sites(
            repository: Census.Repository.ID,
            tool: Census.Lint.Tool? = nil,
            rule: Swift.String? = nil,
            limit: Cardinal = Census.Lint.Sites.bound,
            after: Cardinal = 0
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Lint.Sites {
            try await Self.read(self, Census.Query.Sites(repository: repository, tool: tool, rule: rule, limit: limit, after: after))
        }

        public func mentions(
            module: Swift.String,
            name: Swift.String,
            hiding hidden: [Census.Repository.ID] = [],
            limit: Cardinal = Census.Mention.Report.bound,
            after: Cardinal = 0
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Mention.Report {
            try await Self.read(self, Census.Query.Mentions(module: module, name: name, hiding: hidden, limit: limit, after: after))
        }

        public func record(_ sweep: Census.Sweep) async throws(ISO.`9075`.`3`.Error) -> Census.Sweep.Recorded {
            try await Self.write(self, Census.Query.Sweeping(sweep, sweeps: Kept.sweeps, summaries: Kept.summaries, history: Kept.history))
        }

        public func record(
            _ header: Census.Sweep.Header,
            parts: @escaping @Sendable (_ each: (Census.Sweep.Part) throws(ISO.`9075`.`3`.Error) -> Void) throws(ISO.`9075`.`3`.Error) -> Void
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Sweep.Recorded {
            try await Self.write(self, Census.Query.Sweeping(header, sweeps: Kept.sweeps, summaries: Kept.summaries, history: Kept.history, parts: parts))
        }

        public func sweeps(
            kind: Census.Check.Kind? = nil,
            sweep: Census.Sweep.ID? = nil,
            limit: Cardinal = 60
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Sweep.Held] {
            try await Self.read(self, Census.Query.Sweeps(kind: kind, sweep: sweep, limit: limit))
        }

        public func results(
            repository: Census.Repository.ID,
            kind: Census.Check.Kind? = nil,
            limit: Cardinal? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Result] {
            try await Self.read(self, Census.Query.Results(repository: repository, kind: kind, limit: limit))
        }

        public func signals(
            repository: Census.Repository.ID? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
            current isCurrent: Swift.Bool = false
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Signal.Found] {
            try await Self.read(self, Census.Query.Signals(repository: repository, visibilities: visibilities, isCurrent: isCurrent))
        }

        public func days(
            repository: Census.Repository.ID,
            kind: Census.Check.Kind? = nil
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Result.Day] {
            try await Self.read(self, Census.Query.Days(repository: repository, kind: kind))
        }

        public func counts(
            repository: Census.Repository.ID? = nil,
            tool: Census.Lint.Tool? = nil,
            rule: Swift.String? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
            current isCurrent: Swift.Bool = false
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Lint.Count] {
            try await Self.read(
                self,
                Census.Query.Counts(repository: repository, tool: tool, rule: rule, visibilities: visibilities, isCurrent: isCurrent)
            )
        }
    }

    extension Census.Store {
        public func place(
            _ listing: Census.Placement.Listing
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            try await Self.write(self, Census.Query.Placing(listing))
        }

        public func notice(
            _ event: GitHub.API.Webhook.Repository,
            answered answer: Census.Placement.Answer,
            owners: [GitHub.API.Owner.Login],
            at: Time.Instant
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Result<Swift.Bool, Census.Repository.Statement.Refusal> {
            try await Self.write(self, Census.Query.Noticing(event, answered: answer, owners: owners, at: at))
        }

        public func clean(keeping count: Cardinal) async throws(ISO.`9075`.`3`.Error) {
            try await Self.write(self, Census.Query.Cleaning(keeping: count, summaries: Kept.summaries, history: Kept.history))
        }

        public func derive() async throws(ISO.`9075`.`3`.Error) -> Census.Run.ID? {
            try await Self.write(self, Census.Query.Settling())
        }

        public func judge(_ verdicts: [Census.Verdict], at: Time.Instant) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Judging(verdicts, at: at))
        }

        public func launch(_ repository: GitHub.API.Repository.Slug, at: Time.Instant) async throws(ISO.`9075`.`3`.Error) -> Time.Instant? {
            guard let placement = try await placements(repository: .init("\(repository)")).first, placement.statement.class == .product else { return nil }
            let kept = Census.Launch.Record.keeping(.init(repository: "\(placement.repository)".lowercased(), at: at))
            if try await launched(repository) == nil { try await database.write { connection throws(ISO.`9075`.`3`.Error) in try kept.execute(connection) } }
            return try await launched(repository)
        }

        public func launched(_ repository: GitHub.API.Repository.Slug) async throws(ISO.`9075`.`3`.Error) -> Time.Instant? {
            guard let placement = try await placements(repository: .init("\(repository)")).first else { return nil }
            let names = ["\(placement.repository)".lowercased()] + placement.statement.former.map { $0.lowercased() }
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) in try Census.Launch.Record.first(of: names).fetch.one(connection) }
        }

        public func state(
            _ changes: [(GitHub.API.Repository.Slug, Census.Repository.Statement.Change)],
            placing placements: [Census.Placement.Change] = [],
            renaming renames: [Census.Placement.Rename] = [],
            at: Time.Instant
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            try await Self.write(self, Census.Query.Stating(changes, placing: placements, renaming: renames, at: at))
        }

        public func state(
            _ statements: [(GitHub.API.Repository.Slug, Census.Repository.Statement)],
            placing placements: [Census.Placement] = [],
            renaming renames: [Census.Placement.Rename] = [],
            at: Time.Instant
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            try await Self.write(self, Census.Query.Stating(statements, placing: placements, renaming: renames, at: at))
        }

        public func placements(
            owner: GitHub.API.Owner.Login? = nil,
            repository: Census.Repository.ID? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every
        ) async throws(ISO.`9075`.`3`.Error) -> [Census.Placement] {
            try await database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Placement] in
                let ownerKey = owner?.underlying.lowercased()
                var nameKey: Swift.String?
                var named = ownerKey
                if let repository {
                    let parts = repository.underlying.lowercased().split(separator: "/", maxSplits: 1).map(Swift.String.init)
                    guard parts.count == 2, ownerKey == nil || ownerKey == parts[0] else { return [] }
                    (named, nameKey) = (parts[0], parts[1])
                }
                let listed = visibilities.map(\.rawValue).sorted()
                return try Census.Placement.Record.of(owner: named, name: nameKey)
                    .where { $0.visibility.in(listed) }
                    .fetch.all(connection, maximum: Census.Bound.fleet)
                    .compactMap(Census.Placement.init)
            }
        }

        public func closed() async throws(ISO.`9075`.`3`.Error) -> [Census.Placement] {
            let visible = GitHub.API.Repository.Visibility.public.rawValue
            return try await database.read { connection throws(ISO.`9075`.`3`.Error) -> [Census.Placement] in
                try Census.Placement.Record.where { $0.visibility.neq(visible) }
                    .order { ($0.owner, $0.name) }
                    .fetch.all(connection, maximum: Census.Bound.fleet)
                    .compactMap(Census.Placement.init)
            }
        }

        public func concealed(showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>) async throws(ISO.`9075`.`3`.Error) -> [Census.Repository.ID] {
            try await Self.read(self, Census.Query.Concealed(showing: visibilities)).map { Census.Repository.ID($0) }
        }

        public func conceals(
            _ repository: Census.Repository.ID,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Bool {
            try await Self.read(self, Census.Query.Conceals(repository, showing: visibilities))
        }

        public func disclosed(
            _ names: [Swift.String],
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Set<Swift.String> {
            Swift.Set(try await Self.read(self, Census.Query.Disclosed(names, showing: visibilities)))
        }

        public func placed() async throws(ISO.`9075`.`3`.Error) -> Int64? {
            try await Self.read(self, Census.Query.Placed())
        }

        public func allocations(
            repository: Census.Repository.ID? = nil,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
            current isCurrent: Swift.Bool = false
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Allocations {
            try await Self.read(self, Census.Query.Allocations(repository: repository, visibilities: visibilities, isCurrent: isCurrent))
        }

        public func comparison(repository: Census.Repository.ID, version: Swift.String? = nil) async throws(ISO.`9075`.`3`.Error) -> Census.Comparison? {
            try await Self.read(self, Census.Query.Comparison(of: repository, version: version))
        }

        public func originals() async throws(ISO.`9075`.`3`.Error) -> [Census.Original] {
            try await Self.read(self, Census.Query.Originals())
        }

        public func exceptions(showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every) async throws(ISO.`9075`.`3`.Error) -> [Census.Exception.Held] {
            try await Self.read(self, Census.Query.Exceptions(showing: visibilities))
        }

        public func issues(_ states: [(Census.Exception.Issue, GitHub.API.Issue.State)], at: Time.Instant) async throws(ISO.`9075`.`3`.Error) -> Swift.Int {
            try await Self.write(self, Census.Query.Issuing(states, at: at))
        }

        public func record(_ index: Census.RFC.Index) async throws(ISO.`9075`.`3`.Error) -> Swift.Bool {
            try await Self.write(self, Census.Query.Indexing(index))
        }

        public func indexed() async throws(ISO.`9075`.`3`.Error) -> Time.Instant? {
            try await Self.read(self, Census.Query.Indexed())
        }

        public func readiness(of repositories: [Census.Repository.ID]) async throws(ISO.`9075`.`3`.Error) -> [Census.Readiness] {
            try await Self.read(self, Census.Query.Readiness(of: repositories))
        }

        public func standings(at: Time.Instant, controls: Census.Controls = .made) async throws(ISO.`9075`.`3`.Error) -> [Census.Standing] {
            try await Self.write(self, Census.Query.Standings(at: at, controls: controls))
        }

        public func built(kind: Census.Check.Kind, limit: Cardinal = 60) async throws(ISO.`9075`.`3`.Error) -> [Census.Sweep.Built] {
            try await Self.read(self, Census.Query.Built(kind: kind, limit: limit))
        }

        public func standing(of repositories: [Census.Repository.ID]) async throws(ISO.`9075`.`3`.Error) -> [Census.Standing] {
            let held = try await Self.read(self, Census.Query.Stood(of: repositories.map { $0.underlying.lowercased() }))
            return held.values.sorted { $0.repository.underlying < $1.repository.underlying }
        }

        public func request(_ requests: [Census.Check.Request]) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Requesting(requests.map(Census.Check.Request.Record.init)))
        }

        public func requests() async throws(ISO.`9075`.`3`.Error) -> [Census.Check.Request] {
            try await Self.read(self, Census.Query.Requests())
        }

        public func record(_ coverage: Census.Coverage) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Covering(coverage))
        }

        public func coverage(repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> Census.Coverage? {
            try await Self.read(self, Census.Query.Coverage(repository: repository))
        }

        public func record(_ conformances: Census.Conformances) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Conforming(conformances))
        }

        public func conformances(repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> Census.Conformances? {
            try await Self.read(self, Census.Query.Conformances(repository: repository))
        }

        public func record(_ testing: Census.Testing) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Testing(testing))
        }

        public func record(_ growth: Census.Growth, controls: Census.Controls = .made) async throws(ISO.`9075`.`3`.Error) -> Census.Check {
            try await Self.write(self, Census.Query.Growing(growth, controls: controls))
        }

        public func record(_ replay: Census.Replay, controls: Census.Controls = .made) async throws(ISO.`9075`.`3`.Error) -> Census.Check {
            let check = Census.Check(replay: replay, controls: controls)
            _ = try await Self.write(self, Census.Query.Checking([.init(check)]))
            return check
        }

        public func record(_ requests: Census.Requests) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Requested(requests))
        }

        public func record(_ speed: Census.Speed) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Speeding(speed))
        }

        public func tests(
            repository: Census.Repository.ID,
            hiding hidden: [Census.Repository.ID] = []
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Testing.Report? {
            try await Self.read(self, Census.Query.Tested(repository: repository, hiding: hidden))
        }

        public func record(_ unused: Census.Unused) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Self.write(self, Census.Query.Unusing(unused))
        }

        public func unused(repository: Census.Repository.ID) async throws(ISO.`9075`.`3`.Error) -> Census.Unused? {
            try await Self.read(self, Census.Query.Unused(repository: repository))
        }
    }
#endif
