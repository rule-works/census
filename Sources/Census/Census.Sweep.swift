public import Git
import Tagged
public import Time

extension Census {
    public struct Sweep: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let run: String
        public let started: Time.Instant?
        public let at: Time.Instant
        public let partial: Bool
        public let rule: String
        public let swift: String
        public let image: String
        public let jobs: [Job]
        public let results: [Census.Result]
        public let lint: [Census.Lint]
        public let rules: [Census.Lint.Count]
        public let sites: [Census.Lint.Site]
        public let sited: [Census.Repository.ID]
        public let gates: [Census.Check]
        public let counts: [Census.Allocation.Count]
        public let uncounted: [Census.Allocation.Uncounted]
        public let hops: [Census.Hop.Count]
        public let hidden: [Census.Hidden.Count]
        public let entries: [Census.Hidden.Entry]
        public let loosenings: [Census.Loosening]
        public let measures: [Census.Measure]
        public let growth: [Census.Allocation.Growth]
        public let unsized: [Census.Allocation.Uncounted]

        public init(
            kind: Census.Check.Kind,
            run: String,
            started: Time.Instant? = nil,
            at: Time.Instant,
            partial: Bool = false,
            rule: String = "",
            swift: String = "",
            image: String = "",
            jobs: [Job] = [],
            results: [Census.Result],
            lint: [Census.Lint],
            rules: [Census.Lint.Count] = [],
            sites: [Census.Lint.Site] = [],
            sited: [Census.Repository.ID] = [],
            gates: [Census.Check] = [],
            counts: [Census.Allocation.Count] = [],
            uncounted: [Census.Allocation.Uncounted] = [],
            hops: [Census.Hop.Count] = [],
            hidden: [Census.Hidden.Count] = [],
            entries: [Census.Hidden.Entry] = [],
            loosenings: [Census.Loosening] = [],
            measures: [Census.Measure] = [],
            growth: [Census.Allocation.Growth] = [],
            unsized: [Census.Allocation.Uncounted] = []
        ) {
            self.kind = kind
            self.run = run
            self.started = started
            self.at = at
            self.partial = partial
            self.rule = rule
            self.swift = swift
            self.image = image
            self.jobs = jobs
            self.results = results
            self.lint = lint
            self.rules = rules
            self.sites = sites
            self.sited = sited
            self.gates = gates
            self.counts = counts
            self.uncounted = uncounted
            self.hops = hops
            self.hidden = hidden
            self.entries = entries
            self.loosenings = loosenings
            self.measures = measures
            self.growth = growth
            self.unsized = unsized
        }
    }
}

extension Census.Sweep {
    public var checks: [Census.Check] { .init(checks: self) }
}

extension Array where Element == Census.Check {
    init(checks sweep: Census.Sweep) {
        self = sweep.results.map(\.check) + sweep.gates
    }
}

extension Census.Sweep {
    public var header: Header {
        .init(kind: kind, run: run, started: started, at: at, partial: partial, rule: rule, swift: swift, image: image, jobs: jobs)
    }

    public var parts: [Part] {
        func key(_ repository: Census.Repository.ID) -> String { repository.underlying.lowercased() }
        let lintOf = Dictionary(grouping: lint) { key($0.repository) }
        let rulesOf = Dictionary(grouping: rules) { key($0.repository) }
        let sitesOf = Dictionary(grouping: sites) { key($0.repository) }
        let located = Set(sited.map(key))
        let countsOf = Dictionary(grouping: counts) { key($0.repository) }
        let uncountedOf = Dictionary(grouping: uncounted) { key($0.repository) }
        let growthOf = Dictionary(grouping: growth) { key($0.repository) }
        let unsizedOf = Dictionary(grouping: unsized) { key($0.repository) }
        let hopsOf = Dictionary(grouping: hops) { key($0.repository) }
        let hiddenOf = Dictionary(grouping: hidden) { key($0.repository) }
        let entriesOf = Dictionary(grouping: entries) { key($0.repository) }
        let looseningsOf = Dictionary(grouping: loosenings) { key($0.repository) }
        let gated = Dictionary(grouping: gates, by: \.kind).mapValues { $0.map(\.repository) }
        var parts = results.map(Part.result)
        for repository in Self.repositories(lint.map(\.repository) + rules.map(\.repository) + sited) {
            let found = located.contains(key(repository)) ? sitesOf[key(repository)] ?? [] : nil
            parts.append(.lint(repository, lintOf[key(repository)] ?? [], rulesOf[key(repository)] ?? [], found))
        }
        parts += gates.map(Part.check)
        var allocated = (gated[.allocations] ?? []) + counts.map(\.repository) + uncounted.map(\.repository)
        allocated += growth.map(\.repository) + unsized.map(\.repository)
        for repository in Self.repositories(allocated) {
            parts.append(
                .allocations(
                    repository,
                    countsOf[key(repository)] ?? [],
                    uncountedOf[key(repository)] ?? [],
                    growth: growthOf[key(repository)] ?? [],
                    unsized: unsizedOf[key(repository)] ?? []
                )
            )
        }
        for repository in Self.repositories((gated[.hops] ?? []) + hops.map(\.repository)) {
            parts.append(.hops(repository, hopsOf[key(repository)] ?? []))
        }
        for repository in Self.repositories((gated[.hidden] ?? []) + hidden.map(\.repository)) {
            parts.append(.hidden(repository, hiddenOf[key(repository)] ?? [], entriesOf[key(repository)] ?? []))
        }
        for repository in Self.repositories(loosenings.map(\.repository)) {
            parts.append(.loosenings(repository, looseningsOf[key(repository)] ?? []))
        }
        let measuresOf = Dictionary(grouping: measures) { key($0.repository) }
        for repository in Self.repositories(measures.map(\.repository)) {
            parts.append(.measures(repository, measuresOf[key(repository)] ?? []))
        }
        return parts
    }

    public var repositories: [Census.Repository.ID] {
        var named = results.map(\.repository) + lint.map(\.repository) + rules.map(\.repository) + sites.map(\.repository)
        named += gates.map(\.repository) + counts.map(\.repository) + uncounted.map(\.repository) + hops.map(\.repository)
        named += hidden.map(\.repository) + entries.map(\.repository) + measures.map(\.repository)
        named += growth.map(\.repository) + unsized.map(\.repository)
        return Self.repositories(named)
    }

    public func filtered(by keeps: (Census.Repository.ID, Git.Object.ID) -> Bool) -> Self {
        let linted = lint.filter { keeps($0.repository, $0.head) }
        let left = Set(lint.filter { !keeps($0.repository, $0.head) }.map { $0.repository.underlying.lowercased() })
        return .init(
            kind: kind,
            run: run,
            started: started,
            at: at,
            partial: partial,
            rule: rule,
            swift: swift,
            image: image,
            jobs: jobs,
            results: results.filter { keeps($0.repository, $0.head) },
            lint: linted,
            rules: rules.filter { keeps($0.repository, $0.head) },
            sites: sites.filter { keeps($0.repository, $0.head) },
            sited: sited.filter { !left.contains($0.underlying.lowercased()) },
            gates: gates.filter { keeps($0.repository, $0.head) },
            counts: counts.filter { keeps($0.repository, $0.head) },
            uncounted: uncounted.filter { keeps($0.repository, $0.head) },
            hops: hops.filter { keeps($0.repository, $0.head) },
            hidden: hidden.filter { keeps($0.repository, $0.head) },
            entries: entries.filter { keeps($0.repository, $0.head) },
            loosenings: loosenings,
            measures: measures.filter { keeps($0.repository, $0.head) },
            growth: growth.filter { keeps($0.repository, $0.head) },
            unsized: unsized.filter { keeps($0.repository, $0.head) }
        )
    }

    static func repositories(_ named: [Census.Repository.ID]) -> [Census.Repository.ID] {
        var seen: Set<String> = []
        return named.filter { seen.insert($0.underlying.lowercased()).inserted }
    }
}
