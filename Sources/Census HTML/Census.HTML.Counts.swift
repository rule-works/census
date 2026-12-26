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
                let totals = allocations.totals
                let left = allocations.left
                let unlisted: [Cardinal] = [
                    left.counts, left.uncounted, left.hops, left.hidden, left.entries, left.growth, left.unsized, left.requests, left.unmade,
                ]
                let rest = unlisted.reduce(0) { $0 + Swift.Int(clamping: $1) }
                summary =
                    Self.number(totals.counted) + " calls counted: " + Self.number(totals.held) + " held, "
                    + Swift.String(Swift.Int(clamping: totals.counted) - Swift.Int(clamping: totals.held)) + " over; "
                    + Self.number(totals.uncounted) + " declarations not counted. " + Self.number(totals.measured) + " calls measured at two sizes: "
                    + Self.number(totals.superlinear) + " grow more than linearly. " + Self.number(totals.requests)
                    + " requests measured at two sizes: " + Self.number(totals.superlinearRequests)
                    + " grow more than linearly, " + Self.number(totals.exceeding) + " over their budget."
                    + (rest == 0 ? "" : " " + Swift.String(rest) + " rows are not listed here.")
                repositories = Table(
                    heads: [words.repositoryLabel, words.counted, words.held, words.over, words.notCounted, words.head],
                    rows: allocations.repositories.map { own in
                        Row(
                            cells: [
                                own.repository.underlying, Self.number(own.counted), Self.number(own.held),
                                Swift.String(Swift.Int(clamping: own.counted) - Swift.Int(clamping: own.held)), Self.number(own.uncounted),
                                own.head?.description ?? "",
                            ],
                            link: (0, Census.Pages.Page.counts(own.repository).address)
                        )
                    }
                )
                reasons = Self.reasons(allocations.reasons, words: words)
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
                unsized = Self.reasons(allocations.unsizedReasons, words: words)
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
                unmade = Self.reasons(allocations.unmadeReasons, words: words)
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
        static func number(_ value: Cardinal) -> Swift.String { Swift.String(Swift.Int(clamping: value)) }

        static func reasons(_ listed: [Census.Allocations.Reason], words: Census.Words) -> Census.HTML.Table {
            Census.HTML.Table(
                heads: [words.repositoryLabel, words.reason, words.declarations],
                rows: listed.map {
                    Census.HTML.Row(
                        cells: [$0.repository.underlying, $0.reason, number($0.declarations)],
                        link: (0, Census.Pages.Page.counts($0.repository).address)
                    )
                }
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
