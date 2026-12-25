#if Refresh
    public import Byte
    public import Cardinal
    public import Census
    import Census_Inventory
    import Census_Rules
    import Census_Store
    import Git
    public import GitHub_API
    import GitHub_API_HTTP_Client
    import HTTP
    import HTTP_Client
    import IETF_RFC_3986
    import IETF_RFC_6750
    public import IETF_RFC_9110
    public import ISO_9075_3
    import JSON
    import Operation
    import Operation_Walk
    import Tagged
    public import Time

    extension Census {
        public actor Refresh {
            let database: any ISO.`9075`.`3`.Database
            let source: Source
            let kept: Cardinal
            let room: Room?
            let deadline: Swift.Duration
            let begin: @Sendable () -> Deadline
            let settling: Swift.Duration
            let pause: @Sendable (Swift.Duration) async -> Swift.Bool
            let now: @Sendable () -> Time.Instant
            let say: @Sendable (Swift.String) -> Void
            var fleet: Swift.Set<Census.Repository.ID> = []
            nonisolated let signals: AsyncStream<Void>
            let signal: AsyncStream<Void>.Continuation
            var storing = false
            var waiting: [CheckedContinuation<Void, Never>] = []
            var stores = 0
            var deriving: Task<Void, Never>?
            var reclaiming: Task<Void, Never>?
            var reclaimed: (at: Time.Instant, made: Swift.Bool)?
            var noticing: Task<Swift.Bool, Never>?

            public init<Database: ISO.`9075`.`3`.Database>(
                database: Database,
                source: Source,
                keeping kept: Cardinal = 30,
                within room: Room? = nil,
                deadline: Swift.Duration = .seconds(25),
                settling: Swift.Duration = .seconds(30),
                clock: some Clock<Swift.Duration>,
                now: @escaping @Sendable () -> Time.Instant,
                say: @escaping @Sendable (Swift.String) -> Void
            ) {
                self.database = database
                self.source = source
                self.kept = kept
                self.room = room
                self.deadline = deadline
                self.begin = { Deadline(deadline, on: clock) }
                self.settling = settling
                self.pause = { span in
                    do {
                        try await clock.sleep(for: span)
                        return true
                    } catch {
                        return false
                    }
                }
                self.now = now
                self.say = say
                (signals, signal) = AsyncStream<Void>.makeStream(bufferingPolicy: .bufferingNewest(1))
            }

            deinit {
                deriving?.cancel()
                reclaiming?.cancel()
                noticing?.cancel()
            }
        }
    }

    extension Census.Refresh {
        public func pushed(_ repository: GitHub.API.Repository.Slug) {
            guard holds(.init(repository.description)) else { return }
            signal.yield()
        }

        public func run(every interval: Swift.Duration, clock: some Clock<Swift.Duration>) async {
            derive()
            await withTaskGroup(of: Void.self) { group in
                group.addTask { [signals] in
                    for await _ in signals { await self.start() }
                }
                group.addTask {
                    while !Task.isCancelled {
                        await self.list()
                        await self.issues()
                        await self.documents()
                        await self.derive()
                        do { try await clock.sleep(for: interval) } catch { return }
                    }
                }
                await group.waitForAll()
            }
        }

        public func held() async throws(Census.Refresh.Failure) -> Held {
            do throws(ISO.`9075`.`3`.Error) {
                let shown = Swift.Set(
                    try await Self.placements(on: database).filter { $0.visibility == .public }.map { $0.repository.description.lowercased() }
                )
                let heads = try await Self.heads(on: database).filter { shown.contains($0.key.underlying.lowercased()) }
                return Held(reader: Census.Revision.Facts.version, owners: source.owners, heads: heads)
            } catch {
                throw .database("\(error)")
            }
        }

        public func received(_ bytes: [Byte]) async throws(Census.Refresh.Failure) -> Census.Run.Ingestion {
            let limit = begin()
            await enter()
            defer { leave() }
            guard !limit.passed() else { throw late() }
            let at = now()
            let (reading, joining, number) = try await Self.reading(bytes, at: at)
            guard !reading.revisions.isEmpty else { throw .refused("the document holds no repository") }
            for facts in reading.revisions {
                let repository = facts.revision.repository.id.underlying
                guard holds(facts.revision.repository.id) else {
                    throw .refused("\(repository) is no repository of this census")
                }
                guard !facts.revision.dirty else { throw .refused("\(repository) was read with uncommitted changes") }
            }
            if reading.apart { try await self.based(reading) }
            if let number { return try await self.pieced(reading, number: number, within: limit) }
            let staying = fleet.isEmpty ? nil : fleet.union(try await unlisted())
            let (kept, database) = (kept, database)
            guard !limit.passed() else { throw late() }
            let work = Task { @concurrent () async -> Swift.Result<Census.Run.Ingestion, ISO.`9075`.`3`.Error> in
                do throws(ISO.`9075`.`3`.Error) {
                    if Task.isCancelled { throw .transaction("cancelled before it began") }
                    return .success(try await Self.store(reading, joining: joining, within: staying, keeping: kept, on: database))
                } catch {
                    return .failure(error)
                }
            }
            let ingestion: Census.Run.Ingestion
            switch await Self.within(limit, work) {
            case .none:
                say("census: a document of \(reading.revisions.count) repositories was given up after \(deadline)")
                throw late()

            case .some(.failure(let error)):
                throw .database("\(error)")

            case .some(.success(let stored)):
                ingestion = stored
            }
            let took = limit.elapsed()
            say("census: run \(ingestion.run.underlying) holds \(reading.revisions.map(\.revision.repository.id.underlying).joined(separator: ", ")) in \(took)")
            stores += 1
            derive()
            return ingestion
        }

        func pieced(
            _ reading: Census.Run.Reading,
            number: Swift.Int,
            within limit: Deadline
        ) async throws(Census.Refresh.Failure) -> Census.Run.Ingestion {
            let database = database
            let work = Task { @concurrent () async -> Swift.Result<Swift.Bool, ISO.`9075`.`3`.Error> in
                do throws(ISO.`9075`.`3`.Error) {
                    if Task.isCancelled { throw .transaction("cancelled before it began") }
                    return .success(try await Self.piece(reading, number: number, on: database))
                } catch {
                    return .failure(error)
                }
            }
            switch await Self.within(limit, work) {
            case .none: throw .database("the piece was not stored within \(deadline): its store was cancelled and is rolled back")
            case .some(.failure(let error)): throw .database("\(error)")
            case .some(.success(false)): throw .refused("the pieces before piece \(number) are not held")
            case .some(.success(true)): return .init(run: .init(0), stored: .zero, known: .zero)
            }
        }

        @concurrent
        static func reading(
            _ bytes: [Byte],
            at: Time.Instant
        ) async throws(Census.Refresh.Failure) -> (reading: Census.Run.Reading, joining: Census.Run.Joining, piece: Swift.Int?) {
            let document: Census.Inventory.Document
            do throws(Census.Inventory.Error) {
                document = try Census.Inventory.Document(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            guard document.reader == Census.Revision.Facts.version else {
                throw .refused("the document's reader is version \(document.reader.underlying); this census stores version \(Census.Revision.Facts.version.underlying)")
            }
            do throws(Census.Inventory.Error) {
                var reading = try Census.Run.Reading(document.tables, name: document.reading ?? "\(at.seconds)", at: at)
                reading.apart = document.apart
                var piece: Swift.Int?
                switch document.cut {
                case .piece(let number): piece = number
                case .rest(let count): reading.pieces = count
                case nil: break
                }
                return (reading, document.reading == nil ? .never : .latest, piece)
            } catch {
                throw .document("\(error)")
            }
        }

        func late() -> Failure {
            .database("the document was not stored within \(deadline): its store was cancelled and is rolled back")
        }

        func unlisted() async throws(Census.Refresh.Failure) -> [Census.Repository.ID] {
            do throws(ISO.`9075`.`3`.Error) {
                return try await Self.placements(on: database)
                    .filter { $0.visibility != .public && !$0.archived }
                    .map { Census.Repository.ID($0.repository.description) }
            } catch {
                throw .database("\(error)")
            }
        }

        func based(_ reading: Census.Run.Reading) async throws(Census.Refresh.Failure) {
            let placements: [Census.Placement]
            do throws(ISO.`9075`.`3`.Error) {
                placements = try await Self.placements(on: database)
            } catch {
                throw .database("\(error)")
            }
            for revision in reading.revisions.map(\.revision) {
                let name = revision.repository.id.underlying
                let stated = placements.first { $0.repository.description.lowercased() == name.lowercased() }?.statement.baselines.map(\.commit) ?? []
                guard stated.contains(revision.commit) else {
                    throw .refused("\(name) was read at \(revision.commit), which is no baseline stated of it: state it first, with its version")
                }
            }
        }

        func derive() {
            guard deriving == nil else { return }
            deriving = Task { await self.settle() }
        }

        func settle() async {
            defer { deriving = nil }
            var seen = -1
            while seen != stores {
                seen = stores
                guard await pause(settling) else { return }
                guard seen == stores else { continue }
                let started = begin()
                do throws(ISO.`9075`.`3`.Error) {
                    if let run = try await Self.derive(on: database) {
                        say("census: run \(run.underlying) was derived in \(started.elapsed())")
                    }
                    try await Self.stand(at: now(), on: database)
                } catch {
                    say("census: the latest run was not derived: \(error)")
                    return
                }
            }
        }

        static func stand<Database: ISO.`9075`.`3`.Database>(at: Time.Instant, on database: Database) async throws(ISO.`9075`.`3`.Error) {
            _ = try await Census.Store(database).standings(at: at)
        }

        static func derive<Database: ISO.`9075`.`3`.Database>(on database: Database) async throws(ISO.`9075`.`3`.Error) -> Census.Run.ID? {
            try await Census.Store(database).derive()
        }

        func enter() async {
            guard storing else {
                storing = true
                return
            }
            await withCheckedContinuation { waiting.append($0) }
        }

        func leave() {
            if waiting.isEmpty {
                storing = false
            } else {
                waiting.removeFirst().resume()
            }
        }

        static func within<Value: Swift.Sendable>(
            _ deadline: Deadline,
            _ work: Task<Swift.Result<Value, ISO.`9075`.`3`.Error>, Never>
        ) async -> Swift.Result<Value, ISO.`9075`.`3`.Error>? {
            let timer = Task {
                guard await deadline.reached() else { return false }
                work.cancel()
                return true
            }
            let result = await work.value
            timer.cancel()
            let passed = await timer.value
            return if passed, case .failure = result { nil } else { result }
        }
    }

    extension Census.Refresh {
        func renames() async throws(Census.Refresh.Failure) -> [Swift.String: Census.Repository.ID] {
            let placements: [Census.Placement]
            do throws(ISO.`9075`.`3`.Error) {
                placements = try await Self.placements(on: database)
            } catch {
                throw .database("\(error)")
            }
            return Census.Placement.renames(of: placements)
        }

        public func swept(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Census.Sweep.Recorded {
            let organization = source.control
            let renamed = try await self.renames()
            let leaving = self.leaving(renamed)
            let (header, left) = try bytes.span.bytes {
                (span: borrowing Swift.Span<Byte>) throws(Census.Refresh.Failure) -> (Census.Sweep.Header, [Census.Repository.ID]) in
                try self.checked(span, organization: organization, renamed: renamed, leaving: leaving)
            }
            let written: Census.Sweep.Recorded
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(header, on: database) { each throws(ISO.`9075`.`3`.Error) in
                    try bytes.span.bytes { (span: borrowing Swift.Span<Byte>) throws(ISO.`9075`.`3`.Error) in
                        do throws(Census.Sweep.Failure<ISO.`9075`.`3`.Error>) {
                            try Census.Sweep.parts(
                                reading: span,
                                header: header,
                                organization: organization,
                                renamed: renamed,
                                leaving: leaving,
                                each
                            )
                        } catch {
                            switch error {
                            case .part(let failure): throw failure
                            case .document(let failure): throw .execution("the sweep read once could not be read again: \(failure)")
                            }
                        }
                    }
                }
            } catch {
                throw .database("\(error)")
            }
            let recorded = Census.Sweep.Recorded(checks: written.checks, lint: written.lint, results: written.results, left: left)
            stores += 1
            derive()
            say("census: the \(header.kind.rawValue) sweep \(header.run) wrote \(recorded.checks) checks, \(recorded.lint) lint counts and \(recorded.results) results")
            if !left.isEmpty {
                let names = left.map(\.underlying).joined(separator: ", ")
                say("census: the \(header.kind.rawValue) sweep \(header.run) left out \(names): moved to an owner this census does not hold")
            }
            return recorded
        }

        func leaving(_ renamed: [Swift.String: Census.Repository.ID]) -> Swift.Set<Swift.String> {
            Swift.Set(renamed.filter { holds(.init($0.key)) && !holds($0.value) }.keys)
        }

        func checked(
            _ span: borrowing Swift.Span<Byte>,
            organization: GitHub.API.Owner.Login,
            renamed: [Swift.String: Census.Repository.ID],
            leaving: Swift.Set<Swift.String>
        ) throws(Census.Refresh.Failure) -> (Census.Sweep.Header, [Census.Repository.ID]) {
            let header: Census.Sweep.Header
            do throws(Census.Inventory.Error) {
                header = try Census.Sweep.header(reading: span)
            } catch {
                throw .document("\(error)")
            }
            var left: Swift.Set<Census.Repository.ID> = []
            do throws(Census.Sweep.Failure<Census.Refresh.Failure>) {
                try Census.Sweep.parts(reading: span, header: header, organization: organization, renamed: renamed, leaving: leaving) { part throws(Census.Refresh.Failure) in
                    if case .left(let repository) = part {
                        left.insert(repository)
                        return
                    }
                    guard holds(part.repository) else { throw .refused("\(part.repository.underlying) is no repository of this census") }
                }
            } catch {
                switch error {
                case .document(let failure): throw .document("\(failure)")
                case .part(let failure): throw failure
                }
            }
            return (header, left.sorted { $0.underlying < $1.underlying })
        }
    }

    extension Census.Refresh {
        public func interfaced(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let interface: Census.Interface
            let tag: Swift.String?
            do throws(Census.Inventory.Error) {
                (interface, tag) = try Census.Interface.read(bytes)
            } catch {
                throw .document("\(error)")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(interface, as: tag, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the interface of \(interface.repository.underlying) at \(interface.head)\(tag.map { ", the tag \($0)," } ?? "") wrote \(written) symbols")
            return written
        }
    }

    extension Census.Refresh {
        public func covered(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let coverage: Census.Coverage
            do throws(Census.Inventory.Error) {
                coverage = try Census.Coverage(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(coverage, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the coverage of \(coverage.repository.underlying) at \(coverage.head) wrote \(written) functions")
            return written
        }
    }

    extension Census.Refresh {
        public func conformed(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let conformances: Census.Conformances
            do throws(Census.Inventory.Error) {
                conformances = try Census.Conformances(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(conformances, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the conformances of \(conformances.repository.underlying) at \(conformances.head) wrote \(written) answers")
            return written
        }
    }

    extension Census.Refresh {
        public func tested(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let testing: Census.Testing
            do throws(Census.Inventory.Error) {
                testing = try Census.Testing(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(testing, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the tests of \(testing.repository.underlying) at \(testing.head) wrote \(written) bodies")
            return written
        }
    }

    extension Census.Refresh {
        public func requested(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let requests: Census.Requests
            do throws(Census.Inventory.Error) {
                requests = try Census.Requests(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(requests, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the requests of \(requests.repository.underlying) at \(requests.head) wrote \(written) lines")
            return written
        }
    }

    extension Census.Refresh {
        public func sped(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let speed: Census.Speed
            do throws(Census.Inventory.Error) {
                speed = try Census.Speed(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(speed, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the speed of \(speed.repository.underlying) at \(speed.head) on \(speed.platform) wrote \(written) measures")
            return written
        }
    }

    extension Census.Refresh {
        public func grown(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Census.Check {
            let growth: Census.Growth
            do throws(Census.Inventory.Error) {
                growth = try Census.Growth(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let check: Census.Check
            do throws(ISO.`9075`.`3`.Error) {
                check = try await Self.record(growth, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the growth of \(growth.repository.underlying) at \(growth.head) is \(check.state)")
            return check
        }
    }

    extension Census.Refresh {
        public func replayed(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Census.Check {
            let replay: Census.Replay
            do throws(Census.Inventory.Error) {
                replay = try Census.Replay(parsing: bytes, at: now())
            } catch {
                throw .document("\(error)")
            }
            guard holds(replay.repository) else { throw .refused("\(replay.repository.underlying) is no repository of this census") }
            let check: Census.Check
            do throws(ISO.`9075`.`3`.Error) {
                check = try await Self.record(replay, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the replay of \(replay.repository.underlying) at \(replay.head) is \(check.state)")
            return check
        }
    }

    extension Census.Refresh {
        public func unused(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let unused: Census.Unused
            do throws(Census.Inventory.Error) {
                unused = try Census.Unused(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(unused, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the unused of \(unused.repository.underlying) at \(unused.head) wrote \(written) symbols")
            return written
        }
    }

    extension Census.Refresh {
        public func harnessed(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let harness: Census.Harness
            do throws(Census.Inventory.Error) {
                harness = try Census.Harness(parsing: bytes, organization: source.control)
            } catch {
                throw .document("\(error)")
            }
            if let hidden = harness.results.first(where: { !holds($0.repository) }) {
                throw .refused("\(hidden.repository.underlying) is no repository of this census")
            }
            let written: Cardinal
            do throws(ISO.`9075`.`3`.Error) {
                written = try await Self.record(harness, on: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the harness (\(harness.tool)) \(harness.run) wrote \(written) results")
            return written
        }
    }

    extension Census.Refresh {
        public func placed(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Cardinal {
            let listing: Census.Placement.Listing
            do throws(Census.Inventory.Error) {
                listing = try Census.Placement.Listing(parsing: bytes)
            } catch {
                throw .document("\(error)")
            }
            let placed: Swift.Result<Cardinal, Census.Repository.Statement.Refusal>
            do throws(ISO.`9075`.`3`.Error) {
                placed = try await Self.place(listing, on: database)
            } catch {
                throw .database("\(error)")
            }
            let written: Cardinal
            switch placed {
            case .success(let count): written = count
            case .failure(let refusal): throw .refused("\(refusal)")
            }
            say("census: a listing of \(listing.owners.count) owners placed \(written) repositories")
            stores += 1
            derive()
            return written
        }

        public func state(
            _ changes: [(GitHub.API.Repository.Slug, Census.Repository.Statement.Change)],
            placing placements: [Census.Placement.Change] = [],
            renaming renames: [Census.Placement.Rename] = [],
            at: Time.Instant
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            let stated = try await Self.state(changes, placing: placements, renaming: renames, at: at, on: database)
            stores += 1
            derive()
            return stated
        }
    }

    extension Census.Refresh {
        func holds(_ repository: Census.Repository.ID) -> Swift.Bool {
            let id = repository.underlying
            guard let slash = id.firstIndex(of: "/") else { return false }
            let owner = id[..<slash].lowercased()
            return source.owners.contains { $0.underlying.lowercased() == owner }
        }

        func stand(for repositories: [Census.Repository.ID]) {
            fleet = Swift.Set(repositories)
        }

        func list() async {
            do throws(Census.Refresh.Failure) {
                stand(for: try await Self.listing(source).map { Census.Repository.ID($0.description) })
                say("census: \(fleet.count) repositories")
            } catch {
                say("census: the fleet could not be listed: \(error)")
            }
            signal.yield()
        }

        func issues() async {
            let held: [Census.Exception.Issue]
            do throws(ISO.`9075`.`3`.Error) {
                held = try await Self.excepting(on: database)
            } catch {
                say("census: the exceptions could not be read: \(error)")
                return
            }
            var asked: [Census.Exception.Issue] = []
            for issue in held where !asked.contains(issue) { asked.append(issue) }
            guard !asked.isEmpty else { return }
            let read = await Self.issues(asked, of: source, say: say)
            do throws(ISO.`9075`.`3`.Error) {
                _ = try await Self.issues(read, at: now(), on: database)
            } catch {
                say("census: the states of \(read.count) issues could not be kept: \(error)")
            }
        }

        static func issues(
            _ issues: [Census.Exception.Issue],
            of source: Source,
            say: @Sendable (Swift.String) -> Void
        ) async -> [(Census.Exception.Issue, GitHub.API.Issue.State)] {
            let github: GitHub.API
            do throws(Census.Refresh.Failure) {
                github = try source.api { reason in .issues(reason) }
            } catch {
                say("census: the issues of exceptions could not be read: \(error)")
                return []
            }
            var read: [(Census.Exception.Issue, GitHub.API.Issue.State)] = []
            for issue in issues {
                do throws(GitHub.API.Failure) {
                    read.append((issue, try await github.issues.read(issue.repository, number: issue.number.underlying).state))
                } catch {
                    say("census: issue \(issue) could not be read: \(Self.text(error, reading: "issue \(issue)"))")
                }
            }
            return read
        }

        static func excepting<Database: ISO.`9075`.`3`.Database>(on database: Database) async throws(ISO.`9075`.`3`.Error) -> [Census.Exception.Issue] {
            let checks = try await Census.Store(database).exceptions().map(\.exception.issue)
            return checks + (try await Census.Rules(database).verdicts()).filter { $0.judgement == .exception }.compactMap(\.issue)
        }

        static func issues<Database: ISO.`9075`.`3`.Database>(
            _ states: [(Census.Exception.Issue, GitHub.API.Issue.State)],
            at: Time.Instant,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Int {
            try await Census.Store(database).issues(states, at: at)
        }

        func start() async {
            do throws(Census.Refresh.Failure) {
                if try await Self.waits(source) {
                    say("census: a run of the reader waits already and reads this push")
                    return
                }
            } catch {
                say("census: whether a run of the reader waits is not known (\(error)); it is started")
            }
            do throws(Census.Refresh.Failure) {
                try await Self.start(source)
                say("census: the reader was started")
            } catch {
                say("census: the reader was not started: \(error)")
            }
        }

        static func placements<Database: ISO.`9075`.`3`.Database>(on database: Database) async throws(ISO.`9075`.`3`.Error) -> [Census.Placement] {
            try await Census.Store(database).placements()
        }

        static func heads<Database: ISO.`9075`.`3`.Database>(on database: Database) async throws(ISO.`9075`.`3`.Error) -> [Census.Repository.ID: Swift.String] {
            try await Census.Store(database).heads()
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ header: Census.Sweep.Header,
            on database: Database,
            parts: @escaping @Sendable (_ each: (Census.Sweep.Part) throws(ISO.`9075`.`3`.Error) -> Void) throws(ISO.`9075`.`3`.Error) -> Void
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Sweep.Recorded {
            try await Census.Store(database).record(header, parts: parts)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ sweep: Census.Sweep,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Sweep.Recorded {
            try await Census.Store(database).record(sweep)
        }

        static func state<Database: ISO.`9075`.`3`.Database>(
            _ changes: [(GitHub.API.Repository.Slug, Census.Repository.Statement.Change)],
            placing placements: [Census.Placement.Change],
            renaming renames: [Census.Placement.Rename],
            at: Time.Instant,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            try await Census.Store(database).state(changes, placing: placements, renaming: renames, at: at)
        }

        static func place<Database: ISO.`9075`.`3`.Database>(
            _ listing: Census.Placement.Listing,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Result<Cardinal, Census.Repository.Statement.Refusal> {
            try await Census.Store(database).place(listing)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ report: Census.Coverage,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Census.Store(database).record(report)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ report: Census.Conformances,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Census.Store(database).record(report)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ report: Census.Testing,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Census.Store(database).record(report)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ growth: Census.Growth,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Check {
            try await Census.Store(database).record(growth)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ replay: Census.Replay,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Check {
            try await Census.Store(database).record(replay)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ speed: Census.Speed,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Census.Store(database).record(speed)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ requests: Census.Requests,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Census.Store(database).record(requests)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ report: Census.Unused,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Census.Store(database).record(report)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ interface: Census.Interface,
            as tag: Swift.String?,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            guard let tag else { return try await Census.Store(database).record(interface) }
            return try await Census.Store(database).record(interface, as: tag)
        }

        static func record<Database: ISO.`9075`.`3`.Database>(
            _ harness: Census.Harness,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Cardinal {
            try await Census.Store(database).record(harness)
        }

        static func store<Database: ISO.`9075`.`3`.Database>(
            _ reading: Census.Run.Reading,
            carrying: Swift.Bool,
            within fleet: Swift.Set<Census.Repository.ID>?,
            keeping kept: Cardinal,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Run.Ingestion {
            let store = Census.Store(database)
            let ingestion =
                carrying ? try await store.ingest(carrying: reading, within: fleet) : try await store.ingest(reading)
            try await store.prune(keeping: kept)
            return ingestion
        }

        static func store<Database: ISO.`9075`.`3`.Database>(
            _ reading: Census.Run.Reading,
            joining: Census.Run.Joining,
            within fleet: Swift.Set<Census.Repository.ID>?,
            keeping kept: Cardinal,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Census.Run.Ingestion {
            try await database.write { connection throws(ISO.`9075`.`3`.Error) -> Census.Run.Ingestion in
                let ingestion = try Census.Query.Joining(reading, joining: joining, within: fleet).run(connection)
                try Census.Query.Trimming(keeping: kept).run(connection)
                return ingestion
            }
        }

        static func piece<Database: ISO.`9075`.`3`.Database>(
            _ reading: Census.Run.Reading,
            number: Swift.Int,
            on database: Database
        ) async throws(ISO.`9075`.`3`.Error) -> Swift.Bool {
            try await Census.Store(database).piece(reading, number: number)
        }

        static func listing(_ source: Source) async throws(Census.Refresh.Failure) -> [GitHub.API.Repository.Slug] {
            var repositories: [GitHub.API.Repository.Slug] = []
            for owner in source.owners { repositories += try await listing(owner, of: source) }
            return repositories
        }

        static func listing(_ owner: GitHub.API.Owner.Login, of source: Source) async throws(Census.Refresh.Failure) -> [GitHub.API.Repository.Slug] {
            guard let size = GitHub.API.Page.Size(rawValue: 100), let limit = Operation.Walk.Limit(pages: 100, items: 10_000)
            else { throw .listing("the listing's limits are out of range") }
            let github = try source.api { reason in .listing(reason) }
            let request = GitHub.API.Organization.Repositories(organization: .init(owner.underlying), type: .all, page: .first, size: size)
            do {
                let summaries = try await GitHub.API.Traversal.walk(
                    github.organizations,
                    GitHub.API.Organizations.Repositories.self,
                    from: request,
                    limit: limit,
                    duplicate: .first,
                    order: .server
                )
                return
                    summaries
                    .filter { !$0.archived && !$0.disabled }
                    .map { GitHub.API.Repository.Slug(owner: owner, name: $0.name) }
            } catch {
                throw .listing("cannot list the repositories of \(owner): \(error)")
            }
        }

        static let waiting: Swift.Set<GitHub.API.Workflow.Run.Status> = [.requested, .queued, .pending, .waiting]

        static func waits(_ source: Source) async throws(Census.Refresh.Failure) -> Swift.Bool {
            guard let size = GitHub.API.Page.Size(rawValue: 20) else { throw .start("the page size is out of range") }
            let github = try source.api { reason in .start(reason) }
            do throws(GitHub.API.Failure) {
                let runs = try await github.workflows.runs(.init(repository: source.workflows, workflow: .file(source.workflow), size: size))
                return runs.items.contains { $0.status.map(waiting.contains) ?? false }
            } catch {
                throw .start(Self.text(error, reading: "the list of runs"))
            }
        }

        static func start(_ source: Source) async throws(Census.Refresh.Failure) {
            let github = try source.api { reason in .start(reason) }
            do throws(GitHub.API.Failure) {
                try await github.workflows.dispatch(source.workflows, workflow: .file(source.workflow), .init(branch: "main"))
            } catch {
                throw .start(Self.text(error, reading: "the dispatch"))
            }
        }

        static func text(_ failure: GitHub.API.Failure, reading what: Swift.String) -> Swift.String {
            switch failure {
            case .refused(_, let status): "GitHub answered \(status.code)"
            case .unreadable: "GitHub's answer to \(what) could not be read"
            case .unprintable: "the request could not be written"
            case .unreachable: "GitHub could not be reached"
            default: "\(failure)"
            }
        }
    }

    extension Census.Refresh {
        public func planned(_ bytes: [Swift.UInt8]) async throws(Census.Refresh.Failure) -> Census.Sweep.Plan {
            let plan: Census.Sweep.Plan
            do throws(Census.Inventory.Error) {
                plan = try Census.Sweep.Plan(parsing: bytes, organization: source.control)
            } catch {
                throw .document("\(error)")
            }
            if let hidden = plan.parts.flatMap(\.repositories).first(where: { !holds($0) }) {
                throw .refused("\(hidden.underlying) is no repository of this census")
            }
            do throws(ISO.`9075`.`3`.Error) {
                try await Census.Sweep.Plan.record(plan, in: database)
            } catch {
                throw .database("\(error)")
            }
            say("census: the \(plan.kind) sweep \(plan.run) plans \(plan.parts.count) parts of \(plan.parts.flatMap(\.repositories).count) repositories")
            return plan
        }
    }

    extension Census.Refresh {
        public typealias Request = IETF.RFC.`9110`.Message.Request<[Byte]>
        public typealias Answer = IETF.RFC.`9110`.Message.Response<[Byte]>

        public func answer(
            _ request: Request,
            from workflows: Workflows?,
            signed secret: Swift.String?,
            onIngested: (@Sendable () -> Void)? = nil
        ) async -> Answer? {
            guard let route = Hook.Route(request) else { return nil }
            do throws(Failure) {
                if route == .readings, request.method == .get {
                    return Self.json(.ok, JSON(try await self.held()))
                }
                guard route != .replays && workflows != nil || route.isSigned && secret != nil else {
                    return Answer(status: .notFound, headers: [], content: [])
                }
                guard request.method == .post else { return Answer(status: .methodNotAllowed, headers: [], content: []) }
                var body: [Swift.UInt8] { (request.content ?? []).map(\.bitPattern) }
                guard try await admits(request, body: body, on: route, from: workflows, signed: secret) else {
                    return Answer(status: .unauthorized, headers: [], content: [])
                }
                try await admit()
                switch route {
                case .readings:
                    let ingestion = try await self.received(request.content ?? [])
                    if ingestion.run.underlying > 0 { onIngested?() }
                    return Self.json(.created, JSON(ingestion))

                case .sweeps:
                    let recorded = try await self.swept(body)
                    var answer: [(Swift.String, JSON)] = [
                        ("checks", .number(Swift.Int(clamping: recorded.checks))),
                        ("lint", .number(Swift.Int(clamping: recorded.lint))),
                    ]
                    if !recorded.left.isEmpty { answer.append(("left", .array(recorded.left.map { .string($0.underlying) }))) }
                    return Self.json(.created, .object(answer))

                case .plans:
                    let plan = try await self.planned(body)
                    onIngested?()
                    return Self.json(
                        .created,
                        .object([
                            ("parts", .number(plan.parts.count)),
                            ("repositories", .number(plan.parts.flatMap(\.repositories).count)),
                        ])
                    )

                case .harnesses:
                    let written = try await self.harnessed(body)
                    return Self.json(.created, .object([("results", .number(Swift.Int(clamping: written)))]))

                case .interfaces:
                    let written = try await self.interfaced(body)
                    return Self.json(.created, .object([("symbols", .number(Swift.Int(clamping: written)))]))

                case .coverages:
                    let written = try await self.covered(body)
                    return Self.json(.created, .object([("functions", .number(Swift.Int(clamping: written)))]))

                case .conformances:
                    let written = try await self.conformed(body)
                    return Self.json(.created, .object([("answers", .number(Swift.Int(clamping: written)))]))

                case .tests:
                    let written = try await self.tested(body)
                    return Self.json(.created, .object([("bodies", .number(Swift.Int(clamping: written)))]))

                case .growth:
                    let check = try await self.grown(body)
                    return Self.json(.created, .object([("state", .string(check.state.rawValue))]))

                case .replays:
                    let check = try await self.replayed(body)
                    return Self.json(.created, .object([("state", .string(check.state.rawValue))]))

                case .requests:
                    let written = try await self.requested(body)
                    return Self.json(.created, .object([("requests", .number(Swift.Int(clamping: written)))]))

                case .speeds:
                    let written = try await self.sped(body)
                    return Self.json(.created, .object([("measures", .number(Swift.Int(clamping: written)))]))

                case .unused:
                    let written = try await self.unused(body)
                    return Self.json(.created, .object([("symbols", .number(Swift.Int(clamping: written)))]))

                case .placements:
                    let written = try await self.placed(body)
                    return Self.json(.created, .object([("placed", .number(Swift.Int(clamping: written)))]))
                }
            } catch {
                switch error {
                case .document(let reason):
                    return Self.json(.badRequest, .object([("error", .string(reason))]))

                case .refused(let reason):
                    return Self.json(.init(422), .object([("error", .string(reason))]))

                case .full(let reason):
                    return Self.json(.init(507), .object([("error", .string(reason))]))

                case .listing, .start, .database, .issues, .index, .keys:
                    return Self.json(.serviceUnavailable, .object([("error", .string("the census could not be written just now"))]))
                }
            }
        }

        func admits(
            _ request: Request,
            body: @autoclosure () -> [Swift.UInt8],
            on route: Hook.Route,
            from workflows: Workflows?,
            signed secret: Swift.String?
        ) async throws(Failure) -> Swift.Bool {
            if let secret, route.isSigned, let signature = request.headers[IETF.RFC.`9110`.Field.Name(unchecked: Hook.signature)].first?.text,
                Hook.verifies(signature, body: body(), secret: secret)
            {
                return true
            }
            guard let workflows, route != .replays, let field = request.headers[.authorization].first else { return false }
            let bearer: IETF.RFC.`6750`.Bearer
            do throws(IETF.RFC.`6750`.Bearer.Error) {
                bearer = try IETF.RFC.`6750`.Bearer.parse(from: field.text)
            } catch {
                return false
            }
            return try await workflows.admits(bearer.token, on: route)
        }

        static func json(_ status: IETF.RFC.`9110`.Status, _ json: JSON) -> Answer {
            Answer(
                status: status,
                headers: [IETF.RFC.`9110`.Field(name: .contentType, value: IETF.RFC.`9110`.Field.Value(unchecked: "application/json"))],
                content: [Byte](utf8: json.serialize())
            )
        }
    }
#endif
