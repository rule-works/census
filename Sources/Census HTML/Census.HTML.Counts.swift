#if HTML
    public import Census
    public import Census_Words
    import Cardinal
    import Census_Routing
    import Git
    public import HTML
    import Tagged

    extension Census.HTML {
        public struct Counts: Sendable {
            let words: Census.Words
            let summary: Swift.String
            let repositories: Table
            let reasons: Table
            let calls: Table
            let hops: Table
            let hidden: Table
            let entries: Table
            let growth: Table
            let unsized: Table
            let requests: Table
            let unmade: Table

            public init(_ allocations: Census.Allocations, words: Census.Words = .english) {
                self.words = words
                let counts = allocations.counts
                let uncounted = allocations.uncounted
                let superlinear = allocations.growth.count { $0.grows == .superlinear }
                summary =
                    Swift.String(counts.count) + " calls counted: " + Swift.String(counts.count(where: \.held)) + " held, "
                    + Swift.String(counts.count { !$0.held }) + " over; " + Swift.String(uncounted.count)
                    + " declarations not counted. " + Swift.String(allocations.growth.count) + " calls measured at two sizes: "
                    + Swift.String(superlinear) + " grow more than linearly. " + Swift.String(allocations.requests.count)
                    + " requests measured at two sizes: " + Swift.String(allocations.requests.count { $0.grows == .superlinear })
                    + " grow more than linearly, " + Swift.String(allocations.requests.count(where: \.exceeds)) + " over their budget."
                var names: [Census.Repository.ID] = []
                for name in counts.map(\.repository) + uncounted.map(\.repository) where !names.contains(name) { names.append(name) }
                names.sort { $0.underlying.utf8.lexicographicallyPrecedes($1.underlying.utf8) }
                repositories = Table(
                    heads: [words.repositoryLabel, words.counted, words.held, words.over, words.notCounted, words.head],
                    rows: names.map { name in
                        let own = counts.filter { $0.repository == name }
                        let left = uncounted.filter { $0.repository == name }
                        return Row(
                            cells: [
                                name.underlying, Swift.String(own.count), Swift.String(own.count(where: \.held)),
                                Swift.String(own.count { !$0.held }), Swift.String(left.count),
                                (own.first?.head ?? left.first?.head)?.description ?? "",
                            ],
                            link: (0, Census.Pages.Page.counts(name).address)
                        )
                    }
                )
                reasons = Self.reasons(uncounted, words: words)
                hops = Table(
                    heads: [words.repositoryLabel, words.functions, words.canChangeExecutor, words.startATask, words.unknown, words.neither, words.head],
                    rows: allocations.hops.map { count in
                        Row(
                            cells: [
                                count.repository.underlying, Swift.String(Swift.Int(clamping: count.functions)),
                                Swift.String(Swift.Int(clamping: count.switches)), Swift.String(Swift.Int(clamping: count.spawns)),
                                Swift.String(Swift.Int(clamping: count.unknown)), Swift.String(Swift.Int(clamping: count.neither)),
                                count.head.description,
                            ],
                            link: (0, Census.Pages.Page.counts(count.repository).address)
                        )
                    }
                )
                hidden = Table(
                    heads: [words.repositoryLabel, words.functions, words.hidden] + Census.Hidden.Sources.names.map { $0.prefix(1).uppercased() + $0.dropFirst() }
                        + [words.unknown, words.clean, words.head],
                    rows: allocations.hidden.map { count in
                        Row(
                            cells: [
                                count.repository.underlying, Swift.String(Swift.Int(clamping: count.functions)),
                                Swift.String(Swift.Int(clamping: count.hidden)),
                            ] + [Cardinal](count.sources).map { Swift.String(Swift.Int(clamping: $0)) } + [
                                Swift.String(Swift.Int(clamping: count.unknown)), Swift.String(Swift.Int(clamping: count.clean)),
                                count.head.description,
                            ],
                            link: (0, Census.Pages.Page.counts(count.repository).address)
                        )
                    }
                )
                entries = Table(
                    heads: [words.repositoryLabel, words.function, words.reads, words.lines],
                    rows: allocations.entries.map { entry in
                        Row(
                            cells: [
                                entry.repository.underlying, entry.function, entry.sources.joined(separator: ", "),
                                entry.lines.joined(separator: " "),
                            ],
                            link: (0, Census.Pages.Page.counts(entry.repository).address)
                        )
                    }
                )
                growth = Table(
                    heads: [words.repositoryLabel, words.target, words.call, words.grows, words.count, words.bytes],
                    rows: allocations.growth.map { measured in
                        Row(
                            cells: [
                                measured.repository.underlying, measured.target, measured.call, measured.grows.description,
                                Swift.String(Swift.Int(clamping: measured.small.calls)) + " → " + Swift.String(Swift.Int(clamping: measured.large.calls)),
                                Swift.String(Swift.Int(clamping: measured.small.bytes)) + " → " + Swift.String(Swift.Int(clamping: measured.large.bytes)),
                            ],
                            link: (0, Census.Pages.Page.counts(measured.repository).address)
                        )
                    }
                )
                unsized = Self.reasons(allocations.unsized, words: words)
                requests = Table(
                    heads: [words.repositoryLabel, words.target, words.request, words.grows, words.count, words.bytes, words.budget, words.state],
                    rows: allocations.requests.map { measured in
                        Row(
                            cells: [
                                measured.repository.underlying, measured.target, measured.call, measured.grows.description,
                                Swift.String(Swift.Int(clamping: measured.small.calls)) + " → " + Swift.String(Swift.Int(clamping: measured.large.calls)),
                                Swift.String(Swift.Int(clamping: measured.small.bytes)) + " → " + Swift.String(Swift.Int(clamping: measured.large.bytes)),
                                measured.budget.map { Swift.String(Swift.Int(clamping: $0)) } ?? "", measured.exceeds ? "over" : "held",
                            ],
                            link: (0, Census.Pages.Page.counts(measured.repository).address)
                        )
                    }
                )
                unmade = Self.reasons(allocations.unmade, words: words)
                calls = Table(
                    heads: [words.repositoryLabel, words.target, words.call, words.count, words.expected, words.state],
                    rows: counts.map { count in
                        Row(
                            cells: [
                                count.repository.underlying, count.target, count.call, Swift.String(Swift.Int(clamping: count.count)),
                                Swift.String(Swift.Int(clamping: count.expected)), count.held ? "held" : "over",
                            ],
                            link: (0, Census.Pages.Page.counts(count.repository).address)
                        )
                    }
                )
            }
        }
    }

    extension Census.HTML.Counts {
        static func reasons(_ left: [Census.Allocation.Uncounted], words: Census.Words) -> Census.HTML.Table {
            var byReason: [(Census.Repository.ID, Swift.String, Swift.Int)] = []
            for each in left {
                if let index = byReason.firstIndex(where: { $0.0 == each.repository && $0.1 == each.reason }) {
                    byReason[index].2 += 1
                } else {
                    byReason.append((each.repository, each.reason, 1))
                }
            }
            return Census.HTML.Table(
                heads: [words.repositoryLabel, words.reason, words.declarations],
                rows: byReason.map { Census.HTML.Row(cells: [$0.0.underlying, $0.1, Swift.String($0.2)], link: (0, Census.Pages.Page.counts($0.0).address)) }
            )
        }
    }

    extension Census.HTML.Counts: HTML.View {
        public var body: some HTML.View {
            HTML.p { summary }
            repositories
            HTML.h2 { words.notCountedByReason }
            reasons
            HTML.h2 { words.calls }
            calls
            HTML.h2 { words.growth }
            HTML.p { words.growthNote }
            growth
            if !unsized.rows.isEmpty {
                HTML.h2 { words.notSizedByReason }
                unsized
            }
            HTML.h2 { words.requests }
            HTML.p { words.requestsNote }
            requests
            if !unmade.rows.isEmpty {
                HTML.h2 { words.requestsNotMeasuredByReason }
                unmade
            }
            HTML.h2 { words.hops }
            HTML.p { words.hopsNote }
            hops
            HTML.h2 { words.hiddenDependencies }
            HTML.p { words.hiddenNote }
            hidden
            if !entries.rows.isEmpty {
                HTML.h2 { words.whereHiddenDependenciesComeIn }
                entries
            }
        }
    }
#endif
