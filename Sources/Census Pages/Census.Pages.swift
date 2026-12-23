#if ISO_9075
    public import Cardinal
    public import Census
    import Census_Rules
    import Census_Store
    public import GitHub
    public import ISO_9075_Call_Level_Interface
    import Tagged
    public import Time

    extension Census.Pages {
        public init<Database: ISO.`9075`.Database>(
            _ database: Database,
            showing visibilities: Swift.Set<GitHub.Repository.Visibility> = [.public],
            measuring size: (@Sendable () async -> Cardinal?)? = nil,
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
                    let signals = input.run == nil ? try await Self.signals(on: database, of: input.repository, hiding: hidden) : []
                    var worklist = Census.Worklist(shown, signals: signals, depths: heights)
                    let excepted = judged.exceptions.filter { asked($0.package) }.map(Census.Worklist.Item.init)
                    if !excepted.isEmpty { worklist.exceptions = excepted }
                    worklist.heights = [Census.Height](heights.filter { asked($0.key) && !Self.hides(hidden, package: $0.key) })
                    guard let repository = input.repository else { return worklist }
                    let placed = try await Self.placements(on: database, owner: nil, repository: repository, hiding: hidden, showing: visibilities)
                    if shown.isEmpty, signals.isEmpty, try await !Self.holds(repository, on: database, in: input.run), placed.isEmpty {
                        throw .notFound
                    }
                    let held = try await Self.shown(on: database, hiding: hidden)
                    do throws(ISO.`9075`.Error) {
                        let store = Census.Store(database)
                        worklist.checks = try await store.checks(repository: repository, kind: nil, state: nil)
                            .filter { held.contains($0.repository.underlying.lowercased()) }
                        worklist.lint = try await store.lint(repository: repository, tool: nil)
                            .filter { held.contains($0.repository.underlying.lowercased()) }
                        if held.contains(repository.underlying.lowercased()) {
                            let compiled = try await store.compiled(repository: repository)
                            if !compiled.isEmpty { worklist.compiled = compiled }
                        }
                        if input.run == nil { worklist.levels = try await Census.Rules(database).levels(of: repository) }
                    } catch {
                        throw .unreadable
                    }
                    if let first = placed.first {
                        let catalogue = try await Self.catalogue(on: database, hiding: hidden)
                        worklist.placement = first.at(depth: catalogue.entry(of: .init(first.repository.description))?.depth)
                    }
                    return worklist
                },
                findings: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    let rules = input.rule.map { [$0] } ?? Census.Rule.allCases
                    let findings = try await Self.findings(on: database, of: rules, in: input.run, hiding: hidden)
                    do throws(ISO.`9075`.Error) {
                        let read = try await Census.Rules(database).reading(of: rules, in: input.run, hiding: hidden.map { $0.underlying.lowercased() })
                        return .init(findings: findings, rules: read)
                    } catch {
                        throw .unreadable
                    }
                },
                runs: { _ throws(Census.Absence) in
                    try await Self.runs(on: database)
                },
                checks: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let shown = try await Self.shown(on: database, hiding: hidden)
                    return try await Self.stored(
                        try await Census.Store(database)
                            .checks(repository: input.repository, kind: input.kind, state: input.state)
                            .filter { shown.contains($0.repository.underlying.lowercased()) }
                    )
                },
                lint: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let shown = try await Self.shown(on: database, hiding: hidden)
                    return try await Self.stored(
                        try await Census.Store(database)
                            .lint(repository: input.repository, tool: input.tool)
                            .filter { shown.contains($0.repository.underlying.lowercased()) }
                    )
                },
                rules: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let shown = try await Self.shown(on: database, hiding: hidden)
                    let counts = try await Self.stored(
                        try await Census.Store(database)
                            .counts(repository: input.repository, tool: input.tool, rule: input.rule)
                            .filter { shown.contains($0.repository.underlying.lowercased()) }
                    )
                    let asked = input.repository != nil || input.rule != nil
                    return Census.Lint.Rules(totals: Census.Lint.Total.of(counts), counts: asked ? counts : [])
                },
                sweeps: { input throws(Census.Absence) in
                    let disclosed = try await Self.disclosed(on: database, showing: visibilities)
                    let sweeps = try await Self.stored(
                        try await Census.Store(database).sweeps(kind: input.kind, sweep: input.sweep, limit: input.limit ?? 60)
                            .filter { Self.discloses(disclosed, run: $0.run) }
                    )
                    if input.sweep != nil, sweeps.isEmpty { throw .notFound }
                    return Census.Sweeps(database: await size?(), sweeps: sweeps)
                },
                plans: { _ throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    guard let now else { throw .notFound }
                    let shown = try await Self.shown(on: database, hiding: hidden)
                    let disclosed = try await Self.disclosed(on: database, showing: visibilities)
                    return try await Self.stored(
                        try await Census.Sweep.Plan.running(since: Time.Instant(secondsSinceUnixEpoch: now().seconds - 8 * 3_600), in: database)
                            .filter { Self.discloses(disclosed, run: $0.run) }
                            .map { Census.Sweep.Plan($0, showing: { shown.contains($0.underlying.lowercased()) }) }
                    )
                },
                harness: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    return try await Self.stored(
                        try await Census.Store(database)
                            .harness(repository: input.repository, tool: input.tool)
                            .filter { !Self.hides(hidden, $0.repository) }
                    )
                },
                loosenings: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    return try await Self.stored(
                        try await Census.Store(database)
                            .loosenings(repository: input.repository, limit: Census.Loosening.listed)
                            .filter { !Self.hides(hidden, $0.repository) }
                    )
                },
                sites: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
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
                    do throws(ISO.`9075`.Error) {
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
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
                    guard try await Self.holds(input.repository, on: database, in: input.run) else { throw .notFound }
                    return try await Self.stored(
                        try await Census.Rules(database).traits(in: input.run)
                            .filter { Census.Package.lies($0.package, in: input.repository) }
                    )
                },
                burden: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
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
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let shown = try await Self.shown(on: database, hiding: hidden)
                    do throws(ISO.`9075`.Error) {
                        let held = try await Census.Store(database).allocations(repository: input.repository)
                        func shows(_ repository: Census.Repository.ID) -> Swift.Bool { shown.contains(repository.underlying.lowercased()) }
                        return Census.Allocations(
                            counts: held.counts.filter { shows($0.repository) },
                            uncounted: held.uncounted.filter { shows($0.repository) },
                            hops: held.hops.filter { shows($0.repository) },
                            hidden: held.hidden.filter { shows($0.repository) },
                            entries: held.entries.filter { shows($0.repository) },
                            growth: held.growth.filter { shows($0.repository) },
                            unsized: held.unsized.filter { shows($0.repository) },
                            requests: held.requests.filter { shows($0.repository) },
                            unmade: held.unmade.filter { shows($0.repository) }
                        )
                    } catch {
                        throw .unreadable
                    }
                },
                ready: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let repositories = try await Self.stored(try await Census.Store(database).repositories(in: nil))
                    let asked =
                        repositories
                        .filter { !Self.hides(hidden, $0) }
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
                                reasons: readiness.reasons.map {
                                    Self.names(hidden, in: $0.text) ? .init(kind: $0.kind, state: $0.state, text: "a private repository is named in it") : $0
                                },
                                exceptions: readiness.exceptions
                            )
                            shown.changes = changes
                            shown.tag = readiness.tag
                            return shown
                        }
                    )
                },
                results: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    return try await Self.stored(
                        try await Census.Store(database).results(repository: input.repository, kind: input.kind, limit: input.limit)
                    )
                },
                days: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    return try await Self.stored(try await Census.Store(database).days(repository: input.repository, kind: input.kind))
                },
                catalogue: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    return try await Self.catalogue(on: database, hiding: hidden).filtered(class: input.stated, name: input.name)
                },
                entry: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let found = try await Self.stored(try await Census.Rules(database).entry(of: input.repository, in: nil))
                    guard let entry = found else { throw .notFound }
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
                    do throws(ISO.`9075`.Error) {
                        checks = try await Census.Store(database).checks(repository: nil, kind: nil, state: nil)
                            .filter { listed.contains($0.repository.underlying.lowercased()) }
                        exceptions = try await Census.Store(database).exceptions()
                            .filter { listed.contains($0.repository.underlying.lowercased()) }
                    } catch {
                        throw .unreadable
                    }
                    let (judged, heights) = try await Self.worklist(on: database, in: nil, hiding: hidden)
                    let signals = try await Self.signals(on: database, of: nil, hiding: hidden)
                    let work = Cardinal(Swift.UInt(Census.Worklist(judged.findings, signals: signals, depths: heights).items.count))
                    return Census.Status(packages: Cardinal(Swift.UInt(catalogue.entries.count)), checks: checks, exceptions: exceptions, work: work)
                },
                placement: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    let placed = try await Self.placements(
                        on: database,
                        owner: input.owner,
                        repository: input.repository,
                        hiding: hidden,
                        showing: visibilities
                    )
                    if input.repository != nil, placed.isEmpty { throw .notFound }
                    let catalogue = try await Self.catalogue(on: database, hiding: hidden)
                    return placed.map { placement in
                        placement.at(depth: catalogue.entry(of: .init(placement.repository.description))?.depth)
                    }
                },
                thinning: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
                    let result: Census.Thinning
                    let verdicts: [Census.Verdict]
                    let open: Swift.Set<Swift.String>
                    do throws(ISO.`9075`.Error) {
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
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
                    let result: Census.Shape.Rows
                    let verdicts: [Census.Verdict]
                    do throws(ISO.`9075`.Error) {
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
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
                    let result = try await Self.stored(try await Census.Rules(database).locks(in: input.run))
                    return result.filtered(hiding: { Self.hides(hidden, $0) }, repository: input.repository)
                },
                namesakes: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.atom)
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
                    let result: [Census.Namesake]
                    do throws(ISO.`9075`.Error) {
                        let verdicts = try await Census.Rules(database).verdicts()
                        result = Census.Namesake.judged(try await Census.Rules(database).namesakes(in: input.run), by: verdicts)
                    } catch {
                        throw .unreadable
                    }
                    return Census.Namesake.filtered(result, hiding: { Self.hides(hidden, $0) }, atom: input.atom)
                },
                settled: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
                    let result = try await Self.stored(try await Census.Rules(database).settled(in: input.run))
                    return result.filter { entry in
                        guard !Self.hides(hidden, entry.repository) else { return false }
                        guard let repository = input.repository else { return true }
                        return repository.underlying.lowercased() == entry.repository.underlying.lowercased()
                    }
                },
                roles: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    if let run = input.run, try await !Self.runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
                    let result = input.run == nil ? try await roles.value() : try await Self.roles(on: database, in: input.run)
                    return Census.Role.filtered(result, hiding: { Self.hides(hidden, $0) }, role: input.role)
                },
                symbols: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let interface = try await Self.stored(try await Census.Store(database).interface(repository: input.repository))
                    guard let interface else { throw .notFound }
                    return interface
                },
                declarations: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities)
                    return try await Self.stored(
                        try await Census.Rules(database).matches(
                            of: Census.Interface.Matches.words(of: input.words),
                            hiding: Swift.Array(hidden),
                            limit: input.limit ?? Census.Interface.Matches.bound
                        )
                    )
                },
                coverage: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let held = try await Self.stored(try await Census.Store(database).coverage(repository: input.repository))
                    guard let held else { throw .notFound }
                    return held
                },
                conformances: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let held = try await Self.stored(try await Census.Store(database).conformances(repository: input.repository))
                    guard let held else { throw .notFound }
                    return held
                },
                tests: { input throws(Census.Absence) in
                    let hidden = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let store = Census.Store(database)
                    guard let held = try await Self.stored(try await store.tests(repository: input.repository, hiding: Swift.Array(hidden))) else { throw .notFound }
                    return held
                },
                comparison: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let held = try await Self.stored(try await Census.Store(database).comparison(repository: input.repository))
                    guard let held else { throw .notFound }
                    return held
                },
                unused: { input throws(Census.Absence) in
                    _ = try await Self.hidden(on: database, showing: visibilities, asking: input.repository)
                    let held = try await Self.stored(try await Census.Store(database).unused(repository: input.repository))
                    guard let held else { throw .notFound }
                    return held
                }
            )
            self.dating = { question throws(Census.Absence) in
                let hidden = try await Self.hidden(on: database, showing: visibilities)
                let shown = Census.Age.Question(
                    run: question.run,
                    repository: question.repository.flatMap { Self.hides(hidden, $0) ? nil : $0 }
                )
                return try await Self.stored(try await Census.Store(database).age(shown))
            }
        }
    }

    extension Census.Pages {
        static func placements<Database: ISO.`9075`.Database>(
            on database: Database,
            owner: GitHub.Owner.Login?,
            repository: Census.Repository.ID?,
            hiding hidden: Swift.Set<Census.Repository.ID>,
            showing shown: Swift.Set<GitHub.Repository.Visibility>
        ) async throws(Census.Absence) -> [Census.Placement] {
            return try await Self.stored(
                try await Census.Store(database).placements(owner: owner, repository: repository)
                    .filter { shown.contains($0.visibility) && !hides(hidden, Census.Repository.ID($0.repository.description)) }
            )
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

        static func hidden<Database: ISO.`9075`.Database>(
            on database: Database,
            showing shown: Swift.Set<GitHub.Repository.Visibility>,
            asking repository: Census.Repository.ID? = nil
        ) async throws(Census.Absence) -> Swift.Set<Census.Repository.ID> {
            let placements: [Census.Placement]
            let held: [Census.Repository.ID]
            do throws(ISO.`9075`.Error) {
                placements = try await Census.Store(database).placements(owner: nil, repository: nil)
                held = try await Census.Store(database).repositories(in: nil)
            } catch {
                throw .unreadable
            }
            let placed = Swift.Set(placements.map { $0.repository.description.lowercased() })
            var hidden = Swift.Set(placements.filter { !shown.contains($0.visibility) }.map { Census.Repository.ID($0.repository.description.lowercased()) })
            if !shown.contains(.private) {
                hidden.formUnion(held.filter { !placed.contains($0.underlying.lowercased()) }.map { Census.Repository.ID($0.underlying.lowercased()) })
            }
            if let repository, hides(hidden, repository) { throw .notFound }
            return hidden
        }

        static func disclosed<Database: ISO.`9075`.Database>(
            on database: Database,
            showing shown: Swift.Set<GitHub.Repository.Visibility>
        ) async throws(Census.Absence) -> Swift.Set<Swift.String>? {
            guard !shown.contains(.private) else { return nil }
            let placements = try await Self.stored(try await Census.Store(database).placements(owner: nil, repository: nil))
            return Swift.Set(placements.filter { shown.contains($0.visibility) }.map { $0.repository.description.lowercased() })
        }

        static func discloses(_ disclosed: Swift.Set<Swift.String>?, run: Swift.String) -> Swift.Bool {
            guard let disclosed else { return true }
            let site = "https://github.com/"
            guard run.lowercased().hasPrefix(site) else { return true }
            let parts = run.dropFirst(site.count).split(separator: "/", maxSplits: 2, omittingEmptySubsequences: false)
            guard parts.count >= 2 else { return false }
            return disclosed.contains("\(parts[0])/\(parts[1])".lowercased())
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

        static func catalogue<Database: ISO.`9075`.Database>(
            on database: Database,
            hiding hidden: Swift.Set<Census.Repository.ID>
        ) async throws(Census.Absence) -> Census.Catalogue {
            let catalogue = try await Self.stored(try await Census.Rules(database).catalogue(in: nil))
            return catalogue.without { hides(hidden, $0) }
        }

        static func findings<Database: ISO.`9075`.Database>(
            on database: Database,
            of rules: [Census.Rule],
            in run: Census.Run.ID?,
            hiding hidden: Swift.Set<Census.Repository.ID>
        ) async throws(Census.Absence) -> [Census.Finding] {
            if let run, try await !runs(on: database).contains(where: { $0.id == run }) { throw .notFound }
            let found = try await Self.stored(try await Census.Rules(database).judged(of: rules, in: run))
            return Self.shown(found, hiding: hidden).findings
        }

        static func worklist<Database: ISO.`9075`.Database>(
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
            return Census.Judged(findings: shown(judged.findings), exceptions: shown(judged.exceptions))
        }

        static func signals<Database: ISO.`9075`.Database>(
            on database: Database,
            of repository: Census.Repository.ID?,
            hiding hidden: Swift.Set<Census.Repository.ID>
        ) async throws(Census.Absence) -> [Census.Signal.Found] {
            let shown = try await shown(on: database, hiding: hidden)
            return try await Self.stored(
                try await Census.Store(database).signals(repository: repository)
                    .filter { shown.contains($0.repository.underlying.lowercased()) }
            )
        }

        static func shown<Database: ISO.`9075`.Database>(
            on database: Database,
            hiding hidden: Swift.Set<Census.Repository.ID>
        ) async throws(Census.Absence) -> Swift.Set<Swift.String> {
            let repositories = try await Self.stored(try await Census.Store(database).repositories(in: nil))
            return Swift.Set(repositories.filter { !hides(hidden, $0) }.map { $0.underlying.lowercased() })
        }

        static func stored<Value>(_ read: @autoclosure () async throws(ISO.`9075`.Error) -> Value) async throws(Census.Absence) -> Value {
            do throws(ISO.`9075`.Error) {
                return try await read()
            } catch {
                throw .unreadable
            }
        }

        static func runs<Database: ISO.`9075`.Database>(on database: Database) async throws(Census.Absence) -> [Census.Run] {
            return try await Self.stored(try await Census.Store(database).runs())
        }

        static func roles<Database: ISO.`9075`.Database>(on database: Database, in run: Census.Run.ID?) async throws(Census.Absence) -> [Census.Role] {
            return try await Self.stored(try await Census.Rules(database).roles(in: run))
        }

        static func holds<Database: ISO.`9075`.Database>(
            _ repository: Census.Repository.ID,
            on database: Database,
            in run: Census.Run.ID?
        ) async throws(Census.Absence) -> Swift.Bool {
            let repositories = try await Self.stored(try await Census.Store(database).repositories(in: run))
            return repositories.contains { $0.underlying.lowercased() == repository.underlying.lowercased() }
        }
    }
#endif
