#if Store
    public import Census
    import Census_Rules
    import Census_SQL
    import Git
    import GitHub_API
    import ISO_9075_3
    import SQL
    import Sweep
    import Tagged

    extension Census.Check {
        struct Forks {
            private var known: [Swift.String: Census.Check.Known] = [:]
            private var failed: [Swift.String: [Sweep::Sweep.Unpassed]] = [:]

            init(
                judging checks: some Swift.Sequence<Census.Check>,
                on connection: borrowing some ISO.`9075`.`3`.Connection & ~Copyable & ~Escapable
            ) throws(ISO.`9075`.`3`.Error) {
                let red = checks.filter { $0.state == .red && $0.kind.isPlatform }
                guard !red.isEmpty else { return }
                let repositories = Swift.Set(red.map { $0.repository.underlying.lowercased() })
                let placements = try Census.Placement.Record.all.measurable().fetch.all(connection, maximum: Census.Bound.fleet)
                var baselines: [Swift.String: (names: [Swift.String], head: Swift.String, differences: [Swift.String])] = [:]
                for placement in placements.compactMap(Census.Placement.init) {
                    let name = placement.repository.description.lowercased()
                    guard repositories.contains(name), let baseline = placement.statement.baseline(of: placement.statement.matches)
                    else { continue }
                    let former = placement.statement.former.map { $0.lowercased() }.filter { $0 != name }
                    baselines[name] = ([name] + former, baseline.description, placement.statement.differences ?? [])
                }
                guard !baselines.isEmpty else { return }
                let checked = red.filter { baselines[$0.repository.underlying.lowercased()] != nil }
                let results = try Census.Result.Record
                    .unpassed(of: Swift.Array(baselines.keys), at: Swift.Array(Swift.Set(checked.map { $0.head.description })))
                    .fetch.all(connection, maximum: Census.Bound.fleet)
                for (repository, head, kind, run, text) in results {
                    failed[Self.key(repository, head, kind, run)] = text.flatMap { [Sweep::Sweep.Unpassed](stored: $0) }
                }
                let originals = try Census.Comparison.Result
                    .unpassed(of: baselines.values.flatMap(\.names), at: baselines.values.map(\.head))
                    .fetch.all(connection, maximum: Census.Bound.fleet)
                var fails: [Swift.String: [Swift.String]] = [:]
                for (repository, head, kind, text) in originals {
                    let unpassed = text.flatMap { [Sweep::Sweep.Unpassed](stored: $0) } ?? []
                    fails[Self.key(repository, head, kind)] = unpassed.compactMap { $0.outcome == .failed ? $0.test : nil }
                }
                for check in checked {
                    let name = check.repository.underlying.lowercased()
                    guard let baseline = baselines[name] else { continue }
                    let tests = baseline.names.flatMap { repository in
                        check.kind.originals.flatMap { fails[Self.key(repository, baseline.head, $0.description)] ?? [] }
                    }
                    known[Self.key(name, check.kind.description)] = .init(differences: baseline.differences, original: tests)
                }
            }

            private static func key(_ parts: Swift.String...) -> Swift.String {
                parts.joined(separator: "\u{0}")
            }
        }
    }

    extension Census.Check.Forks {
        func judged(_ check: Census.Check) -> Census.Check {
            let name = check.repository.underlying.lowercased()
            guard let known = known[Self.key(name, check.kind.description)] else { return check }
            let unpassed = failed[Self.key(name, check.head.description, check.kind.description, check.run)]
            return check.judged(failing: unpassed, against: known)
        }
    }
#endif
