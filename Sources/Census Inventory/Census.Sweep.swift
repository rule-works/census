#if Inventory
    public import Byte
    import Cardinal
    public import Census
    import Git
    public import GitHub_API
    import IETF_RFC_3339
    import JSON
    import Sweep
    import Tagged
    import Time

    extension Census.Sweep {
        public init(
            parsing bytes: [Swift.UInt8],
            organization: GitHub.API.Owner.Login,
            renamed: [Swift.String: Census.Repository.ID] = [:]
        ) throws(Census.Inventory.Error) {
            self = try bytes.span.bytes { (span: borrowing Swift.Span<Byte>) throws(Census.Inventory.Error) -> Self in
                try Self(reading: span, organization: organization, renamed: renamed)
            }
        }

        init(reading span: borrowing Swift.Span<Byte>, organization: GitHub.API.Owner.Login, renamed: [Swift.String: Census.Repository.ID] = [:]) throws(Census.Inventory.Error) {
            let header = try Self.header(reading: span)
            var results: [Census.Result] = []
            var lint: [Census.Lint] = []
            var rules: [Census.Lint.Count] = []
            var sites: [Census.Lint.Site] = []
            var sited: [Census.Repository.ID] = []
            var gated: [Census.Check.Kind: [Census.Check]] = [:]
            var counts: [Census.Allocation.Count] = []
            var uncounted: [Census.Allocation.Uncounted] = []
            var hops: [Census.Hop.Count] = []
            var hidden: [Census.Hidden.Count] = []
            var entries: [Census.Hidden.Entry] = []
            var loosenings: [Census.Loosening] = []
            var measures: [Census.Measure] = []
            var growth: [Census.Allocation.Growth] = []
            var unsized: [Census.Allocation.Uncounted] = []
            var measured: [Census.Measured] = []
            do throws(Census.Sweep.Failure<Never>) {
                try Self.parts(reading: span, header: header, organization: organization, renamed: renamed) { (part: Part) throws(Never) in
                    switch part {
                    case .result(let result): results.append(result)

                    case .lint(let repository, let counted, let ruled, let found):
                        lint += counted
                        rules += ruled
                        if let found {
                            let key = repository.underlying.lowercased()
                            sites.removeAll { $0.repository.underlying.lowercased() == key }
                            sites += found
                            sited.append(repository)
                        }

                    case .check(let check): gated[check.kind, default: []].append(check)

                    case .allocations(_, let lines, let declarations, let grown, let left):
                        counts += lines
                        uncounted += declarations
                        growth += grown
                        unsized += left

                    case .hops(_, let counted): hops += counted

                    case .hidden(_, let counted, let found):
                        hidden += counted
                        entries += found

                    case .loosenings(_, let found): loosenings += found

                    case .measures(_, let found): measures += found

                    case .measured(let found): measured.append(found)

                    case .left: break
                    }
                }
            } catch {
                switch error {
                case .document(let failure): throw failure
                }
            }
            self.init(
                kind: header.kind,
                run: header.run,
                started: header.started,
                at: header.at,
                partial: header.partial,
                whole: header.whole,
                rule: header.rule,
                swift: header.swift,
                image: header.image,
                jobs: header.jobs,
                results: results,
                lint: lint,
                rules: rules,
                sites: sites,
                sited: sited,
                gates: Self.order.flatMap { gated[$0] ?? [] },
                counts: counts,
                uncounted: uncounted,
                hops: hops,
                hidden: hidden,
                entries: entries,
                loosenings: loosenings,
                measures: measures,
                growth: growth,
                unsized: unsized,
                measured: measured
            )
        }

        public static func header(reading span: borrowing Swift.Span<Byte>) throws(Census.Inventory.Error) -> Header {
            let header: Sweep::Sweep.Header
            do throws(JSON.Error) { header = try Sweep::Sweep.Header.coder.parse(span) } catch { throw .sweep("\(error)") }
            guard let kind = Census.Check.Kind(rawValue: header.platform), kind.isPlatform else { throw .sweep("no platform this census knows: \(header.platform)") }
            guard !header.run.isEmpty else { throw .sweep("no run") }
            guard let at = Self.instant(header.finished) else { throw .sweep("finished is no RFC 3339 time: \(header.finished)") }
            return Header(
                kind: kind,
                run: header.run,
                started: Self.instant(header.started),
                at: at,
                partial: header.partial,
                whole: header.scope == "whole",
                rule: header.rule,
                swift: header.swift,
                image: header.image,
                jobs: Self.jobs(header)
            )
        }

        public static func parts<Written: Swift.Error>(
            reading span: borrowing Swift.Span<Byte>,
            header: Header,
            organization: GitHub.API.Owner.Login,
            renamed: [Swift.String: Census.Repository.ID] = [:],
            leaving: Swift.Set<Swift.String> = [],
            _ each: (Part) throws(Written) -> Void
        ) throws(Census.Sweep.Failure<Written>) {
            do throws(Sweep::Sweep.Record.Failure<Written>) {
                try Sweep::Sweep.Record.read(span) { line throws(Written) in
                    if let repository = Self.repository(of: line), leaving.contains(repository.underlying.lowercased()) {
                        try each(.left(repository))
                        return
                    }
                    for part in Self.parts(of: line, header: header, renamed: renamed) { try each(part) }
                }
            } catch {
                switch error {
                case .document(let failure): throw .document(.sweep("\(failure)"))
                case .line(let failure): throw .part(failure)
                }
            }
        }

        static func repository(of line: Sweep::Sweep.Record.Line) -> Census.Repository.ID? {
            switch line {
            case .result(let result): Self.repository(result.name, owner: result.owner)
            case .lint(let lint): Self.repository(lint.name, owner: lint.owner)
            case .check(_, let check): Self.repository(check.name, owner: check.owner)
            case .hops(let hops): Self.repository(hops.check.name, owner: hops.check.owner)
            case .hidden(let hidden): Self.repository(hidden.check.name, owner: hidden.check.owner)
            case .allocations(let allocations): Self.repository(allocations.check.name, owner: allocations.check.owner)
            case .loosening(let found): Self.repository(found.name, owner: found.owner)
            case .measures(let measured): Self.repository(measured.name, owner: measured.owner)
            }
        }

        static func parts(of line: Sweep::Sweep.Record.Line, header: Header, renamed: [Swift.String: Census.Repository.ID]) -> [Part] {
            let run = header.run
            let at = header.at
            func place(_ name: Swift.String, _ owner: Swift.String) -> Census.Repository.ID? {
                Self.repository(name, owner: owner).map { renamed[$0.underlying.lowercased()] ?? $0 }
            }
            func gate(_ kind: Census.Check.Kind, _ check: Sweep::Sweep.Check, _ more: (Census.Repository.ID, Git.Object.ID) -> Part? = { _, _ in nil }) -> [Part] {
                guard let repository = place(check.name, check.owner) else { return [] }
                let head = check.sha
                let gated = Census.Check(repository: repository, head: head, kind: kind, state: .init(check.state), detail: check.detail, run: run, at: at)
                var parts = [Part.check(gated)] + (more(repository, head).map { [$0] } ?? [])
                if kind.isGate, let measurement = check.measurement {
                    parts.append(
                        .measured(
                            .init(
                                repository: repository,
                                head: head,
                                kind: kind,
                                measurement: measurement,
                                state: gated.state,
                                detail: check.detail,
                                run: run,
                                at: at
                            )
                        )
                    )
                }
                return parts
            }
            switch line {
            case .result(let result):
                guard let repository = place(result.name, result.owner), let head = result.sha else { return [] }
                let recorded = Census.Result(
                    repository: repository,
                    head: head,
                    kind: header.kind,
                    state: .init(result.state),
                    detail: result.detail,
                    tests: result.tests,
                    passed: result.passed,
                    untested: result.untested,
                    unpassed: result.unpassed,
                    testSeconds: result.testing,
                    seconds: result.seconds,
                    run: run,
                    at: at
                )
                guard let measurement = result.measurement else { return [.result(recorded)] }
                return [
                    .result(recorded),
                    .measured(
                        .init(
                            repository: repository,
                            head: head,
                            kind: header.kind,
                            measurement: measurement,
                            state: recorded.state,
                            detail: result.detail,
                            tests: result.tests,
                            passed: result.passed,
                            untested: result.untested,
                            run: run,
                            at: at
                        )
                    ),
                ]

            case .lint(let lint):
                guard let repository = place(lint.name, lint.owner) else { return [] }
                return [Self.linted(lint, repository: repository, head: lint.sha, run: run, at: at)]

            case .check(let section, let check):
                guard let kind = Census.Check.Kind(rawValue: section.description) else { return [] }
                return gate(kind, check)

            case .hops(let hops):
                return gate(.hops, hops.check) { repository, head in
                    .hops(
                        repository,
                        hops.counts.map { counts in
                            [
                                .init(
                                    repository: repository,
                                    head: head,
                                    functions: counts.functions,
                                    switches: counts.switches,
                                    spawns: counts.spawns,
                                    unknown: counts.unknown,
                                    neither: counts.neither,
                                    run: run,
                                    at: at
                                )
                            ]
                        } ?? []
                    )
                }

            case .hidden(let hidden):
                return gate(.hidden, hidden.check) { repository, head in
                    .hidden(
                        repository,
                        hidden.counts.map { [Self.hidden($0, repository: repository, head: head, run: run, at: at)] } ?? [],
                        hidden.entries.map {
                            .init(repository: repository, head: head, function: $0.function, sources: $0.sources, lines: $0.lines, run: run, at: at)
                        }
                    )
                }

            case .allocations(let allocations):
                return gate(.allocations, allocations.check) { repository, head in
                    Self.allocated(allocations.lines, repository: repository, head: head, run: run, at: at)
                }

            case .loosening(let found):
                guard let repository = place(found.name, found.owner) else { return [] }
                return [
                    .loosenings(
                        repository,
                        [
                            .init(
                                repository: repository,
                                commit: found.commit,
                                file: found.file,
                                line: found.line,
                                kind: found.kind,
                                test: found.test,
                                named: found.named,
                                run: run,
                                at: at
                            )
                        ]
                    )
                ]

            case .measures(let measured):
                guard let repository = place(measured.name, measured.owner) else { return [] }
                let measures = measured.measures.compactMap { each -> Census.Measure? in
                    guard let metric = Census.Measure.Metric(rawValue: each.metric), Census.Measure.Metric.timed.contains(metric), !each.suite.isEmpty else { return nil }
                    return .init(repository: repository, head: measured.sha, platform: header.kind, suite: each.suite, metric: metric, value: each.value, run: run, at: at)
                }
                return measures.isEmpty ? [] : [.measures(repository, measures)]
            }
        }

        static let order: [Census.Check.Kind] = [.allocations, .validate, .hops, .hidden, .readme, .interface, .coverage, .conformances, .laws, .settings]

        static func linted(_ lint: Sweep::Sweep.Lint, repository: Census.Repository.ID, head: Git.Object.ID, run: Swift.String, at: Time.Instant) -> Part {
            var read: Sweep::Sweep.Lint.Reading?
            if case .read(let reading) = lint { read = reading }
            let measured = Census.Lint.Tool.allCases.filter { read?.findings[$0.description] != nil && read?.tools.contains($0.description) == false }
            let counts = Census.Lint.Tool.allCases.map { tool in
                Census.Lint(
                    repository: repository,
                    head: head,
                    tool: tool,
                    measured: measured.contains(tool),
                    findings: read?.findings[tool.rawValue] ?? 0,
                    notes: read?.notes[tool.rawValue] ?? 0,
                    run: run,
                    at: at
                )
            }
            let rules = (read?.rules ?? []).compactMap { count -> Census.Lint.Count? in
                guard
                    let tool = Census.Lint.Tool(rawValue: count.tool), measured.contains(tool),
                    let severity = Census.Lint.Severity(rawValue: count.severity), count.findings > 0
                else { return nil }
                return .init(
                    repository: repository,
                    head: head,
                    tool: tool,
                    rule: count.rule.isEmpty ? "unknown" : count.rule,
                    severity: severity,
                    findings: count.findings,
                    run: run,
                    at: at
                )
            }
            let sites = read?.sites?.compactMap { site -> Census.Lint.Site? in
                guard
                    let tool = Census.Lint.Tool(rawValue: site.tool), measured.contains(tool),
                    let severity = Census.Lint.Severity(rawValue: site.severity), severity == .error || severity == .warning
                else { return nil }
                return .init(
                    repository: repository,
                    head: head,
                    tool: tool,
                    rule: site.rule.isEmpty ? "unknown" : site.rule,
                    severity: severity,
                    file: site.file,
                    line: site.line,
                    column: site.column,
                    message: Swift.String(site.message.prefix(Census.Lint.Site.longest)),
                    run: run,
                    at: at
                )
            }
            return .lint(repository, counts, rules, sites)
        }

        static func allocated(
            _ lines: [Sweep::Sweep.Allocations.Line],
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            run: Swift.String,
            at: Time.Instant
        ) -> Part {
            var counts: [Census.Allocation.Count] = []
            var uncounted: [Census.Allocation.Uncounted] = []
            var growth: [Census.Allocation.Growth] = []
            var unsized: [Census.Allocation.Uncounted] = []
            for line in lines {
                switch line {
                case .count(let line):
                    counts.append(
                        .init(
                            repository: repository,
                            head: head,
                            target: line.target,
                            call: line.call,
                            count: line.count,
                            expected: line.expected,
                            held: line.verdict == "held",
                            run: run,
                            at: at
                        )
                    )

                case .uncounted(let line):
                    uncounted.append(
                        .init(repository: repository, head: head, target: line.target, declaration: line.declaration, reason: line.reason, run: run, at: at)
                    )

                case .growth(let line): growth.append(.init(line, repository: repository, head: head, run: run, at: at))
                case .unmeasured(let line): unsized.append(.init(line, repository: repository, head: head, run: run, at: at))
                }
            }
            return .allocations(repository, counts, uncounted, growth: growth, unsized: unsized)
        }

        static func hidden(
            _ counts: Sweep::Sweep.Hidden.Counts,
            repository: Census.Repository.ID,
            head: Git.Object.ID,
            run: Swift.String,
            at: Time.Instant
        ) -> Census.Hidden.Count {
            .init(
                repository: repository,
                head: head,
                functions: counts.functions,
                hidden: counts.hidden,
                unknown: counts.unknown,
                clean: counts.clean,
                sources: .init(
                    taskLocal: counts.local,
                    global: counts.global,
                    clock: counts.clock,
                    random: counts.random,
                    environment: counts.environment,
                    files: counts.files,
                    network: counts.network,
                    processes: counts.processes
                ),
                run: run,
                at: at
            )
        }

        static func jobs(_ header: Sweep::Sweep.Header) -> [Census.Sweep.Job] {
            func job(name: Swift.String, row: Sweep::Sweep.Part?, from job: Sweep::Sweep.Job?) -> Census.Sweep.Job {
                .init(
                    name: name,
                    part: row?.id,
                    tested: row?.tested,
                    members: row?.members,
                    files: row?.files,
                    build: row?.build,
                    test: row?.test,
                    rounds: row?.rounds,
                    seconds: row?.seconds,
                    queued: Self.instant(job == nil ? row?.queued : job?.queued),
                    started: Self.instant(job == nil ? row?.started : job?.started),
                    completed: Self.instant(job == nil ? row?.completed : job?.completed),
                    conclusion: (job == nil ? row?.conclusion : job?.conclusion) ?? ""
                )
            }
            let named = Swift.Set(header.jobs.compactMap(\.part))
            return header.jobs.filter { !$0.name.isEmpty }.map { each in job(name: each.name, row: header.parts.first { $0.id == each.part }, from: each) }
                + header.parts.filter { !named.contains($0.id) }.map { job(name: $0.id, row: $0, from: nil) }
        }

        static func repository(_ name: Swift.String, owner: Swift.String) -> Census.Repository.ID? {
            guard !name.isEmpty else { return nil }
            if name.contains("/") { return .init(name) }
            guard !owner.isEmpty else { return nil }
            return .init("\(owner)/\(name)")
        }

        static func cardinal(_ json: JSON) -> Cardinal? {
            guard !json.isNull, let number = Swift.Int(json), let count = Swift.UInt(exactly: number) else { return nil }
            return Cardinal(count)
        }

        static func instant(_ text: Swift.String?) -> Time.Instant? {
            guard let text, !text.isEmpty else { return nil }
            do throws(IETF.RFC.`3339`.DateTime.Error) {
                return Time.Instant(try IETF.RFC.`3339`.DateTime(text))
            } catch {
                return nil
            }
        }
    }

    extension Census.Check.State {
        init(_ state: Sweep::Sweep.State) {
            self =
                switch state {
                case .green: .green
                case .red: .red
                case .excepted: .excepted
                case .empty: .empty
                case .offplatform: .offplatform
                case .notbuilt: .notbuilt
                case .notrun: .notrun
                }
        }
    }
#endif
