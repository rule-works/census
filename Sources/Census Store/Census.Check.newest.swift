#if Store
    public import GitHub_API
    import Tagged
    public import Census
    import Census_Rules
    import Census_SQL
    import Git
    public import ISO_9075_3
    import SQL

    extension Census.Check {
        public static func newest(
            _ asked: Census.Pages.Checks.Input,
            on connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable,
            showing visibilities: Swift.Set<GitHub.API.Repository.Visibility> = .every,
            current isCurrent: Swift.Bool = false,
            controls: Census.Controls = .made
        ) throws(ISO.`9075`.`3`.Error) -> [Self] {
            let (kind, state) = (asked.kind, asked.state)
            let run = isCurrent ? try Census.Query.Current.run(on: connection) : nil
            let recorded = Census.Pages.Checks.Input(repository: asked.repository, kind: kind, state: state == .green ? nil : state)
            let rows = try Census.Check.Record.latest(recorded)
                .where { if let run { $0.repository.held(in: run) } }
                .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                .fetch.all(connection, maximum: Census.Bound.fleet)
            var latest: [Swift.String: Census.Check] = [:]
            for check in rows.compactMap({ row in try? row.value() }) {
                latest["\(check.repository.underlying)\u{0}\(check.kind.rawValue)"] = check
            }
            if kind == nil || kind == .lint {
                var standing: [Swift.String: [Census.Lint]] = [:]
                let counts = try Census.Lint.Record.standing(repository: asked.repository)
                    .where { if let run { $0.repository.held(in: run) } }
                    .where { if !visibilities.isEvery { $0.repository.shown(to: visibilities) } }
                    .fetch.all(connection, maximum: Census.Bound.fleet)
                for count in counts.compactMap(Census.read) {
                    standing[count.repository.underlying, default: []].append(count)
                }
                for (name, counts) in standing {
                    guard let check = Census.Check(lint: counts, controls: controls), state == nil || state == check.state else { continue }
                    latest["\(name)\u{0}\(check.kind.rawValue)"] = check
                }
            }
            let refusals = try Census.Verdict.Record.where { $0.report.eq(Census.Verdict.Report.conformance.rawValue) }
                .fetch.all(connection, maximum: Census.Bound.fleet)
                .compactMap(Census.Verdict.init)
            let refusing = Swift.Set(refusals.compactMap { $0.key.split(separator: " ").first.map(Swift.String.init) })
            let judging = latest.values.filter {
                $0.kind == .conformances && !$0.outcome.isPassing && refusing.contains($0.repository.underlying.lowercased())
            }
            for check in judging {
                guard let held = try Census.Query.Conformances(repository: check.repository).run(connection) else { continue }
                latest["\(check.repository.underlying)\u{0}\(check.kind.rawValue)"] = check.judged(by: held.answers, at: held.head, refusing: refusals, controls: controls)
            }
            let forks = try Census.Check.Forks(judging: latest.values, on: connection)
            for (key, check) in latest {
                latest[key] = forks.judged(check)
            }
            if let state { latest = latest.filter { $0.value.state == state } }
            let kinds = Census.Check.Kind.allCases
            return latest.values.sorted { first, second in
                if first.repository != second.repository {
                    return first.repository.underlying.utf8.lexicographicallyPrecedes(second.repository.underlying.utf8)
                }
                return (kinds.firstIndex(of: first.kind) ?? 0) < (kinds.firstIndex(of: second.kind) ?? 0)
            }
        }
    }
#endif
