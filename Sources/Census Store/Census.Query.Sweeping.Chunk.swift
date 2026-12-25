#if Store
    import Census
    import Census_Rules
    import Tagged

    extension Census.Query.Sweeping {
        struct Chunk {
            let header: Census.Sweep.Header
            var parts: Swift.Int = 0
            var results: [Census.Result] = []
            var lint: [Census.Lint] = []
            var rules: [Census.Lint.Count] = []
            var sites: [Census.Lint.Site] = []
            var sited: [Census.Repository.ID] = []
            var gates: [Census.Check] = []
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

            init(_ header: Census.Sweep.Header) {
                self.header = header
            }

            mutating func append(_ part: Census.Sweep.Part) {
                parts += 1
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

                case .check(let check): gates.append(check)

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

            var sweep: Census.Sweep {
                .init(
                    kind: header.kind,
                    run: header.run,
                    started: header.started,
                    at: header.at,
                    partial: header.partial,
                    whole: header.whole,
                    rule: header.rule,
                    swift: header.swift,
                    image: header.image,
                    results: results,
                    lint: lint,
                    rules: rules,
                    sites: sites,
                    sited: sited,
                    gates: gates,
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
        }
    }

    extension Census.Sweep.Part {
        var follows: Swift.Bool {
            switch self {
            case .allocations, .hops, .hidden: true
            case .result, .lint, .check, .loosenings, .measures, .measured, .left: false
            }
        }
    }
#endif
