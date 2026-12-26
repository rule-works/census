#if ISO_9075
    import Cardinal
    public import Census
    import Census_Rules
    import Census_Store
    public import GitHub_API
    public import ISO_9075_3
    import Tagged
    public import Time

    extension Census.Pages {
        public init<Database: ISO.`9075`.`3`.Database>(
            _ database: Database,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = [.public],
            measuring storage: (@Sendable () async -> Census.Storage?)? = nil,
            now: (@Sendable () -> Time.Instant)? = nil,
            keeping age: Swift.Duration = .seconds(60)
        ) {
            let roles = Held<[Census.Role]>(for: age) { () async throws(Census.Absence) -> [Census.Role] in
                try await Self.roles(on: database, in: nil)
            }
            self.init(
                worklist: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let (judged, heights) = try await Self.worklist(on: database, in: input.run, hiding: hidden)
                    func asked(_ package: Census.Package.ID) -> Swift.Bool {
                        input.repository.map { Census.Package.lies(package, in: $0) } ?? true
                    }
                    let shown = judged.findings.filter { asked($0.package) }
                    let signals = input.run == nil ? try await Self.signals(on: database, of: input.repository, showing: visibilities) : []
                    var worklist = Census.Worklist(shown, signals: signals, depths: heights)
                    let excepted = judged.exceptions.filter { asked($0.package) }.map(Census.Worklist.Item.init)
                    if !excepted.isEmpty { worklist.exceptions = excepted }
                    let alike = judged.sameShapes.filter { asked($0.package) }.map(Census.Worklist.Item.init)
                    if !alike.isEmpty { worklist.sameShapes = alike }
                    let unrepairable = judged.apart.filter { asked($0.package) }.map(Census.Worklist.Item.init)
                    if !unrepairable.isEmpty { worklist.apart = unrepairable }
                    worklist.heights = [Census.Height](heights.filter { asked($0.key) && !Self.hides(hidden, package: $0.key) })
                    guard let repository = input.repository else { return worklist }
                    let placed = try await Self.placements(on: database, owner: nil, repository: repository, showing: visibilities)
                    if shown.isEmpty, signals.isEmpty, try await !Self.holds(repository, on: database, in: input.run), placed.isEmpty {
                        throw .notFound
                    }
                    let isHeld = try await Self.holds(repository, on: database, in: nil)
                    do throws(ISO.`9075`.`3`.Error) {
                        let store = Census.Store(database)
                        let exceptions = try await store.exceptions(showing: visibilities)
                        worklist.checks = try await store.checks(repository: repository, showing: visibilities, current: true)
                            .map { Self.withholding(hidden, in: $0.judged(by: exceptions)) }
                        worklist.lint = try await store.lint(repository: repository, showing: visibilities, current: true)
                        if isHeld {
                            let compiled = try await store.compiled(repository: repository)
                            if !compiled.isEmpty { worklist.compiled = compiled }
                        }
                        if input.run == nil { worklist.levels = try await Census.Rules(database).levels(of: repository) }
                    } catch {
                        throw .unreadable
                    }
                    if let first = placed.first {
                        let catalogue = try await Self.catalogue(on: database, hiding: hidden)
                        worklist.placement = first.at(catalogue.entry(of: .init(first.repository.description)))
                    }
                    return worklist
                },
                findings: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    let rules = input.rule.map { [$0] } ?? Census.Rule.listed
                    let held = rules.filter { !Census.Rule.usage.contains($0) }
                    let judged = try await Self.findings(on: database, of: held, in: input.run, hiding: hidden)
                    do throws(ISO.`9075`.`3`.Error) {
                        let read = try await Census.Rules(database).reading(of: rules, in: input.run, hiding: hidden.map { $0.underlying.lowercased() })
                        return .init(
                            findings: judged.findings,
                            rules: read.map(Census.Rule.Reading.served),
                            sameShapes: judged.sameShapes.isEmpty ? nil : judged.sameShapes,
                            apart: judged.apart.isEmpty ? nil : judged.apart
                        )
                    } catch {
                        throw .unreadable
                    }
                },
                runs: { _ throws(Census.Absence) in
                    try await Self.runs(on: database)
                },
                checks: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let exceptions = try await Self.stored(try await Census.Store(database).exceptions(showing: visibilities))
                    return try await Self.stored(
                        try await Census.Store(database).checks(
                            repository: input.repository,
                            kind: input.kind,
                            state: input.state,
                            showing: visibilities,
                            current: true
                        )
                    )
                    .map { Self.withholding(hidden, in: $0.judged(by: exceptions)) }
                },
                lint: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    return try await Self.stored(
                        try await Census.Store(database)
                            .lint(repository: input.repository, tool: input.tool, showing: visibilities, current: true)
                    )
                },
                rules: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    let counts = try await Self.stored(
                        try await Census.Store(database).counts(
                            repository: input.repository,
                            tool: input.tool,
                            rule: input.rule,
                            showing: visibilities,
                            current: true
                        )
                    )
                    let asked = input.repository != nil || input.rule != nil
                    return Census.Lint.Rules(totals: Census.Lint.Total.of(counts), counts: asked ? counts : [])
                },
                sweeps: { input throws(Census.Absence) in
                    let found = try await Self.stored(
                        try await Census.Store(database).sweeps(kind: input.kind, sweep: input.sweep, limit: input.limit ?? 60)
                    )
                    let disclosed = try await Self.disclosed(on: database, showing: visibilities, runs: found.map(\.run))
                    let sweeps = found.filter { Self.discloses(disclosed, run: $0.run) }
                    if input.sweep != nil, sweeps.isEmpty { throw .notFound }
                    let held = await storage?()
                    return Census.Sweeps(database: held?.bytes, bound: held?.bound, tables: held?.tables ?? [], sweeps: sweeps)
                },
                plans: { _ throws(Census.Absence) in
                    guard let now else { throw .notFound }
                    let shown = try await Self.shown(on: database, showing: visibilities)
                    let since = Time.Instant(secondsSinceUnixEpoch: now().seconds - 8 * 3_600)
                    let running = try await Self.stored(try await Census.Sweep.Plan.running(since: since, in: database))
                    let disclosed = try await Self.disclosed(on: database, showing: visibilities, runs: running.map(\.run))
                    return
                        running
                        .filter { Self.discloses(disclosed, run: $0.run) }
                        .map { Census.Sweep.Plan($0, showing: { shown.contains($0.underlying.lowercased()) }) }
                },
                harness: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    return try await Self.stored(
                        try await Census.Store(database).harness(repository: input.repository, tool: input.tool, showing: visibilities)
                    )
                },
                loosenings: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    return try await Self.stored(
                        try await Census.Store(database).loosenings(repository: input.repository, showing: visibilities)
                    )
                },
                sites: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else {
                        return .init(repository: input.repository, head: nil, at: nil, kept: [], sites: [], left: 0)
                    }
                    return try await Self.stored(
                        try await Census.Store(database).sites(
                            repository: input.repository,
                            tool: input.tool,
                            rule: input.rule,
                            limit: input.limit ?? Census.Lint.Sites.bound,
                            after: input.after ?? 0
                        )
                    )
                },
                mentions: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    let report: Census.Mention.Report
                    do throws(ISO.`9075`.`3`.Error) {
                        report = try await Census.Store(database).mentions(
                            module: input.module,
                            name: input.name,
                            hiding: Swift.Array(hidden),
                            limit: input.limit ?? Census.Mention.Report.bound,
                            after: input.after ?? 0
                        )
                    } catch {
                        throw .unreadable
                    }
                    if report.declaring.isEmpty { throw .notFound }
                    return report
                },
                traits: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    try await Self.facts(of: input.run, on: database)
                    guard try await Self.holds(input.repository, on: database, in: input.run) else { throw .notFound }
                    return try await Self.stored(
                        try await Census.Rules(database).traits(in: input.run)
                            .filter { Census.Package.lies($0.package, in: input.repository) && !Self.hides(hidden, package: $0.from) }
                    )
                },
                burden: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    try await Self.facts(of: input.run, on: database)
                    if let repository = input.repository, try await !Self.holds(repository, on: database, in: input.run) { throw .notFound }
                    let burdens = try await Self.stored(try await Census.Rules(database).burdens(in: input.run))
                    return burdens.compactMap { burden in
                        if let repository = input.repository {
                            guard Census.Package.lies(burden.package, in: repository) else { return nil }
                        } else if burden.resolved == 0, burden.users.allSatisfy(\.kept.isEmpty) {
                            return nil
                        }
                        return Self.hiding(hidden, in: burden)
                    }
                },
                counts: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    return try await Self.stored(
                        try await Census.Store(database).allocations(
                            repository: input.repository,
                            showing: visibilities,
                            current: true,
                            limit: input.limit ?? Census.Allocations.bound,
                            after: input.after ?? 0
                        )
                    )
                },
                ready: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let repositories = try await Self.stored(try await Census.Store(database).repositories(showing: visibilities))
                    let asked =
                        repositories
                        .filter { repository in
                            input.repository.map { $0.underlying.lowercased() == repository.underlying.lowercased() } ?? true
                        }
                        .sorted { $0.underlying.lowercased().utf8.lexicographicallyPrecedes($1.underlying.lowercased().utf8) }
                    if input.repository != nil, asked.isEmpty { throw .notFound }
                    let changes = asked.count == 1 && input.repository != nil ? try await Self.stored(try await Census.Store(database).changes(of: asked[0])) : nil
                    return try await Self.stored(
                        try await Census.Store(database).readiness(of: asked).map { readiness in
                            var shown = Census.Readiness(
                                repository: readiness.repository,
                                head: readiness.head,
                                state: readiness.state,
                                reasons: readiness.reasons.map {
                                    Self.names(hidden, in: $0.text) ? .init(kind: $0.kind, state: $0.state, text: Self.withheld, causes: $0.causes) : $0
                                },
                                beneath: readiness.beneath.filter { !Self.names(hidden, in: $0.underlying) },
                                readied: readiness.readied,
                                exceptions: readiness.exceptions.filter { !Self.names(hidden, in: "\($0.exception.issue)") }
                            )
                            shown.changes = changes
                            shown.tag = readiness.tag
                            return shown
                        }
                    )
                },
                waits: { _ throws(Census.Absence) in
                    let repositories = try await Self.stored(try await Census.Store(database).repositories(showing: visibilities))
                    return .init(try await Self.stored(try await Census.Store(database).readiness(of: repositories)))
                },
                results: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { return [] }
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let exceptions = try await Self.stored(try await Census.Store(database).exceptions(showing: visibilities))
                    return try await Self.stored(
                        try await Census.Store(database).results(repository: input.repository, kind: input.kind, limit: input.limit)
                    )
                    .map { Self.withholding(hidden, in: $0.judged(by: exceptions)) }
                },
                days: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { return [] }
                    return try await Self.stored(try await Census.Store(database).days(repository: input.repository, kind: input.kind))
                },
                catalogue: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    return try await Self.catalogue(on: database, hiding: hidden).filtered(class: input.stated, name: input.name)
                },
                entry: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let found = try await Self.stored(try await Census.Rules(database).entry(of: input.repository, in: nil))
                    guard let entry = found else {
                        let placed = try await Self.placements(on: database, owner: nil, repository: input.repository, showing: visibilities)
                        guard let fork = placed.first(where: { $0.isFound && $0.class == .fork }) else { throw .notFound }
                        return Census.Catalogue.Entry(repository: .init(fork.repository.description), class: .fork, description: fork.description, platforms: fork.statement.platforms)
                    }
                    return Census.Catalogue.Entry(
                        repository: entry.repository,
                        class: entry.class,
                        computed: entry.computed,
                        depth: entry.depth,
                        description: entry.description,
                        platforms: entry.platforms,
                        embeddedTarget: entry.embeddedTarget,
                        products: entry.products,
                        takes: entry.takes.filter { !Self.hides(hidden, $0) },
                        taken: entry.taken.filter { !Self.hides(hidden, $0) }
                    )
                },
                status: { _ throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    let catalogue = try await Self.catalogue(on: database, hiding: hidden)
                    let listed = Swift.Set(catalogue.entries.map { $0.repository.underlying.lowercased() })
                    let checks: [Census.Check]
                    let exceptions: [Census.Exception.Held]
                    do throws(ISO.`9075`.`3`.Error) {
                        checks = try await Census.Store(database).checks(showing: visibilities)
                            .filter { listed.contains($0.repository.underlying.lowercased()) }
                        exceptions = try await Census.Store(database).exceptions(showing: visibilities)
                            .filter { listed.contains($0.repository.underlying.lowercased()) }
                    } catch {
                        throw .unreadable
                    }
                    let (judged, heights) = try await Self.worklist(on: database, in: nil, hiding: hidden)
                    let signals = try await Self.signals(on: database, of: nil, showing: visibilities)
                    let work = Cardinal(Swift.UInt(Census.Worklist(judged.findings, signals: signals, depths: heights).items.count))
                    return Census.Status(packages: Cardinal(Swift.UInt(catalogue.entries.count)), checks: checks, exceptions: exceptions, work: work)
                },
                placement: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    let placed = try await Self.placements(
                        on: database,
                        owner: input.owner,
                        repository: input.repository,
                        showing: visibilities
                    )
                    if input.repository != nil, placed.isEmpty { throw .notFound }
                    let catalogue = try await Self.catalogue(on: database, hiding: hidden)
                    return placed.map { placement in
                        placement.at(catalogue.entry(of: .init(placement.repository.description)))
                    }
                },
                thinning: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    try await Self.facts(of: input.run, on: database)
                    let result: Census.Thinning
                    let verdicts: [Census.Verdict]
                    let open: Swift.Set<Swift.String>
                    do throws(ISO.`9075`.`3`.Error) {
                        result = try await Census.Rules(database).thinning(in: input.run)
                        verdicts = try await Census.Rules(database).verdicts()
                        open = try await Census.Rules(database).opened()
                    } catch {
                        throw .unreadable
                    }
                    return result.filtered(hiding: { Self.hides(hidden, $0) }, repository: input.repository)
                        .judged(by: verdicts, open: open) { verdict in verdict.shown { Self.hides(hidden, $0) } }
                },
                shapes: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    try await Self.facts(of: input.run, on: database)
                    let result: Census.Shape.Rows
                    let verdicts: [Census.Verdict]
                    do throws(ISO.`9075`.`3`.Error) {
                        result = try await Census.Rules(database).shapes(in: input.run)
                        verdicts = try await Census.Rules(database).verdicts()
                    } catch {
                        throw .unreadable
                    }
                    let report = result.report(hiding: { Self.hides(hidden, $0) }, repository: input.repository)
                    return .init(shapes: Census.Shape.judged(report.shapes, by: verdicts), unread: report.unread)
                },
                locks: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    try await Self.facts(of: input.run, on: database)
                    let result = try await Self.stored(try await Census.Rules(database).locks(in: input.run))
                    return result.filtered(hiding: { Self.hides(hidden, $0) }, repository: input.repository)
                },
                namesakes: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.atom)
                    try await Self.facts(of: input.run, on: database)
                    let result: [Census.Namesake]
                    do throws(ISO.`9075`.`3`.Error) {
                        let verdicts = try await Census.Rules(database).verdicts()
                        result = Census.Namesake.judged(try await Census.Rules(database).namesakes(in: input.run), by: verdicts)
                    } catch {
                        throw .unreadable
                    }
                    return Census.Namesake.filtered(result, hiding: { Self.hides(hidden, $0) }, atom: input.atom)
                },
                settled: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    try await Self.facts(of: input.run, on: database)
                    let result = try await Self.stored(try await Census.Rules(database).settled(in: input.run))
                    return result.filter { entry in
                        guard !Self.hides(hidden, entry.repository) else { return false }
                        guard let repository = input.repository else { return true }
                        return repository.underlying.lowercased() == entry.repository.underlying.lowercased()
                    }
                },
                roles: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    try await Self.facts(of: input.run, on: database)
                    let result = input.run == nil ? try await roles.value() : try await Self.roles(on: database, in: input.run)
                    return Census.Role.filtered(result, hiding: { Self.hides(hidden, $0) }, role: input.role)
                },
                symbols: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { throw .notFound }
                    let interface = try await Self.stored(try await Census.Store(database).interface(repository: input.repository))
                    guard let interface else { throw .notFound }
                    return interface
                },
                declarations: { input throws(Census.Absence) in
                    return try await Self.stored(
                        try await Census.Rules(database).matches(
                            of: Census.Interface.Matches.words(of: input.words),
                            showing: visibilities,
                            limit: input.limit ?? Census.Interface.Matches.bound
                        )
                    )
                },
                coverage: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { throw .notFound }
                    let held = try await Self.stored(try await Census.Store(database).coverage(repository: input.repository))
                    guard let held else { throw .notFound }
                    return held
                },
                conformances: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { throw .notFound }
                    let held = try await Self.stored(try await Census.Store(database).conformances(repository: input.repository))
                    guard let held else { throw .notFound }
                    do throws(ISO.`9075`.`3`.Error) {
                        return held.refusing(try await Census.Rules(database).verdicts())
                    } catch {
                        throw .unreadable
                    }
                },
                tests: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { throw .notFound }
                    let store = Census.Store(database)
                    guard let held = try await Self.stored(try await store.tests(repository: input.repository, hiding: Swift.Array(hidden))) else { throw .notFound }
                    return held
                },
                comparison: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { throw .notFound }
                    let held = try await Self.stored(try await Census.Store(database).comparison(repository: input.repository, version: input.version))
                    guard let held else { throw .notFound }
                    return held
                },
                gaps: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    if let repository = input.repository, try await !Self.reveals(repository, on: database, showing: visibilities) { throw .notFound }
                    return try await Self.stored(
                        try await Census.Rules(database).gaps(
                            of: input.repository,
                            hiding: hidden.map { $0.underlying.lowercased() }.sorted(),
                            limit: input.limit ?? Census.Gaps.listed
                        )
                    )
                },
                unused: { input throws(Census.Absence) in
                    try await Self.ask(on: database, showing: visibilities, input.repository)
                    guard try await Self.reveals(input.repository, on: database, showing: visibilities) else { throw .notFound }
                    let held = try await Self.stored(try await Census.Store(database).unused(repository: input.repository))
                    guard let held else { throw .notFound }
                    return held
                }
            )
            self.dating = { question throws(Census.Absence) in
                var repository = question.repository
                if let asked = repository,
                    try await Self.stored(try await Census.Store(database).conceals(asked, showing: visibilities))
                {
                    repository = nil
                }
                let shown = Census.Age.Question(run: question.run, repository: repository)
                return try await Self.stored(try await Census.Store(database).age(shown))
            }
        }
    }

    extension Census.Pages {
        static func placements<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            owner: GitHub.API.Owner.Login?,
            repository: Census.Repository.ID?,
            showing shown: Swift.Set<GitHub.API.Repository.Visibility>
        ) async throws(Census.Absence) -> [Census.Placement] {
            return try await Self.stored(try await Census.Store(database).placements(owner: owner, repository: repository, showing: shown))
        }

        static func hiding(_ hidden: Swift.Set<Census.Repository.ID>, in burden: Census.Burden) -> Census.Burden? {
            func hides(_ name: Swift.String) -> Swift.Bool { Self.hides(hidden, package: .init(name)) }
            if hides(burden.package.underlying) { return nil }
            func shown(_ names: [Swift.String]) -> [Swift.String] { names.filter { !hides($0) } }
            return Census.Burden(
                package: burden.package,
                dependencies: burden.dependencies.filter { !hides($0.name) },
                users: burden.users.filter { !hides($0.package.underlying) }.map { user in
                    Census.Burden.User(
                        package: user.package,
                        products: user.products,
                        traits: user.traits,
                        built: shown(user.built),
                        unbuilt: shown(user.unbuilt),
                        resolved: shown(user.resolved),
                        kept: shown(user.kept)
                    )
                }
            )
        }

        static func ask<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            showing shown: Swift.Set<GitHub.API.Repository.Visibility>,
            _ repository: Census.Repository.ID?
        ) async throws(Census.Absence) {
            guard let repository else { return }
            if try await Self.stored(try await Census.Store(database).conceals(repository, showing: shown)) { throw .notFound }
        }

        static func hidden<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            showing shown: Swift.Set<GitHub.API.Repository.Visibility>,
            asking repository: Census.Repository.ID? = nil
        ) async throws(Census.Absence) -> Swift.Set<Census.Repository.ID> {
            try await Self.ask(on: database, showing: shown, repository)
            return Swift.Set(try await Self.stored(try await Census.Store(database).concealed(showing: shown)))
        }

        static func reveals<Database: ISO.`9075`.`3`.Database>(
            _ repository: Census.Repository.ID,
            on database: Database,
            showing shown: Swift.Set<GitHub.API.Repository.Visibility>
        ) async throws(Census.Absence) -> Swift.Bool {
            guard !shown.contains(.private) else { return true }
            let named = [repository.underlying]
            return try await !Self.stored(try await Census.Store(database).disclosed(named, showing: shown)).isEmpty
        }

        static func disclosed<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            showing shown: Swift.Set<GitHub.API.Repository.Visibility>,
            runs: [Swift.String]
        ) async throws(Census.Absence) -> Swift.Set<Swift.String>? {
            guard !shown.contains(.private) else { return nil }
            let named = runs.compactMap { Self.repository(of: $0) }
            return try await Self.stored(try await Census.Store(database).disclosed(named, showing: shown))
        }

        static func repository(of run: Swift.String) -> Swift.String? {
            let site = "https://github.com/"
            guard run.lowercased().hasPrefix(site) else { return nil }
            let parts = run.dropFirst(site.count).split(separator: "/", maxSplits: 2, omittingEmptySubsequences: false)
            guard parts.count >= 2 else { return "" }
            return "\(parts[0])/\(parts[1])".lowercased()
        }

        static func discloses(_ disclosed: Swift.Set<Swift.String>?, run: Swift.String) -> Swift.Bool {
            guard let disclosed, let named = Self.repository(of: run) else { return true }
            return disclosed.contains(named)
        }

        static func hides(_ hidden: Swift.Set<Census.Repository.ID>, _ repository: Census.Repository.ID) -> Swift.Bool {
            hidden.contains(Census.Repository.ID(repository.underlying.lowercased()))
        }

        static func hides(_ hidden: Swift.Set<Census.Repository.ID>, package: Census.Package.ID) -> Swift.Bool {
            let parts = package.underlying.lowercased().split(separator: "/", maxSplits: 2, omittingEmptySubsequences: false)
            guard parts.count >= 2 else { return false }
            return hidden.contains(Census.Repository.ID("\(parts[0])/\(parts[1])"))
        }

        static func names(_ hidden: Swift.Set<Census.Repository.ID>, in text: Swift.String) -> Swift.Bool {
            guard !hidden.isEmpty else { return false }
            return text.lowercased().split { !($0.isLetter || $0.isNumber || "-_./".contains($0)) }.contains { word in
                let parts = word.split(separator: "/").map { $0.last == "." ? $0.dropLast() : $0 }
                return zip(parts, parts.dropFirst()).contains { hidden.contains(Census.Repository.ID("\($0)/\($1)")) }
            }
        }

        static func withholding(_ hidden: Swift.Set<Census.Repository.ID>, in check: Census.Check) -> Census.Check {
            guard let ground = check.ground, Self.names(hidden, in: ground.name) else { return check }
            return check.grounded(.init(cause: ground.cause, name: Self.withheld))
        }

        static func withholding(_ hidden: Swift.Set<Census.Repository.ID>, in result: Census.Result) -> Census.Result {
            guard let ground = result.ground, Self.names(hidden, in: ground.name) else { return result }
            return result.grounded(.init(cause: ground.cause, name: Self.withheld))
        }

        static var withheld: Swift.String { "a private repository is named in it" }

        static func catalogue<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            hiding hidden: Swift.Set<Census.Repository.ID>
        ) async throws(Census.Absence) -> Census.Catalogue {
            let catalogue = try await Self.stored(try await Census.Rules(database).catalogue(in: nil))
            return catalogue.without { hides(hidden, $0) }
        }

        static func findings<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            of rules: [Census.Rule],
            in run: Census.Run.ID?,
            hiding hidden: Swift.Set<Census.Repository.ID>
        ) async throws(Census.Absence) -> Census.Judged {
            if let run, try await !runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
            let found = try await Self.stored(try await Census.Rules(database).judged(of: rules, in: run))
            return Self.shown(found, hiding: hidden)
        }

        static func worklist<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            in run: Census.Run.ID?,
            hiding hidden: Swift.Set<Census.Repository.ID>
        ) async throws(Census.Absence) -> (judged: Census.Judged, heights: [Census.Package.ID: Swift.Int]) {
            if let run, try await !runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
            let found = try await Self.stored(try await Census.Rules(database).work(in: run))
            return (Self.shown(found.judged, hiding: hidden), found.heights)
        }

        static func shown(_ judged: Census.Judged, hiding hidden: Swift.Set<Census.Repository.ID>) -> Census.Judged {
            func shown(_ findings: [Census.Finding]) -> [Census.Finding] {
                findings.filter { !Self.hides(hidden, package: $0.package) && !Self.names(hidden, in: $0.detail) }.map { finding in
                    var finding = finding
                    finding.verdict = finding.verdict?.shown { Self.hides(hidden, $0) }
                    return finding
                }
            }
            return Census.Judged(
                findings: shown(judged.findings),
                exceptions: shown(judged.exceptions),
                sameShapes: shown(judged.sameShapes),
                apart: shown(judged.apart)
            )
        }

        static func signals<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            of repository: Census.Repository.ID?,
            showing shown: Swift.Set<GitHub.API.Repository.Visibility>
        ) async throws(Census.Absence) -> [Census.Signal.Found] {
            return try await Self.stored(try await Census.Store(database).signals(repository: repository, showing: shown, current: true))
        }

        static func shown<Database: ISO.`9075`.`3`.Database>(
            on database: Database,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility>
        ) async throws(Census.Absence) -> Swift.Set<Swift.String> {
            let repositories = try await Self.stored(try await Census.Store(database).repositories(showing: visibilities))
            return Swift.Set(repositories.map { $0.underlying.lowercased() })
        }

        static func stored<Value>(_ read: @autoclosure () async throws(ISO.`9075`.`3`.Error) -> Value) async throws(Census.Absence) -> Value {
            do throws(ISO.`9075`.`3`.Error) {
                return try await read()
            } catch {
                throw .unreadable
            }
        }

        static func runs<Database: ISO.`9075`.`3`.Database>(on database: Database) async throws(Census.Absence) -> [Census.Run] {
            return try await Self.stored(try await Census.Store(database).runs())
        }

        static func facts<Database: ISO.`9075`.`3`.Database>(of run: Census.Run.ID?, on database: Database) async throws(Census.Absence) {
            guard let run else { return }
            guard try await Self.stored(try await Census.Store(database).newest())?.id == run else { throw .notFound }
        }

        static func roles<Database: ISO.`9075`.`3`.Database>(on database: Database, in run: Census.Run.ID?) async throws(Census.Absence) -> [Census.Role] {
            return try await Self.stored(try await Census.Rules(database).roles(in: run))
        }

        static func holds<Database: ISO.`9075`.`3`.Database>(
            _ repository: Census.Repository.ID,
            on database: Database,
            in run: Census.Run.ID?
        ) async throws(Census.Absence) -> Swift.Bool {
            let repositories = try await Self.stored(try await Census.Store(database).repositories(in: run))
            return repositories.contains { $0.underlying.lowercased() == repository.underlying.lowercased() }
        }
    }
#endif
