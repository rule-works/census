public import Git
import Product_Macro
import Tagged
public import Time

extension Census {
    @Memberwise
    public struct Sweep: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let run: String
        @Default(nil) public let started: Time.Instant?
        public let at: Time.Instant
        @Default(false) public let partial: Bool
        @Default(false) public let whole: Bool
        @Default("") public let rule: String
        @Default("") public let swift: String
        @Default("") public let image: String
        @Default([]) public let jobs: [Job]
        public let results: [Census.Result]
        public let lint: [Census.Lint]
        @Default([]) public let rules: [Census.Lint.Count]
        @Default([]) public let sites: [Census.Lint.Site]
        @Default([]) public let sited: [Census.Repository.ID]
        @Default([]) public let gates: [Census.Check]
        @Default([]) public let counts: [Census.Allocation.Count]
        @Default([]) public let uncounted: [Census.Allocation.Uncounted]
        @Default([]) public let hops: [Census.Hop.Count]
        @Default([]) public let hidden: [Census.Hidden.Count]
        @Default([]) public let entries: [Census.Hidden.Entry]
        @Default([]) public let loosenings: [Census.Loosening]
        @Default([]) public let measures: [Census.Measure]
        @Default([]) public let growth: [Census.Allocation.Growth]
        @Default([]) public let unsized: [Census.Allocation.Uncounted]
        @Default([]) public let measured: [Census.Measured]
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
        .init(kind: kind, run: run, started: started, at: at, partial: partial, whole: whole, rule: rule, swift: swift, image: image, jobs: jobs)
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
        parts += measured.map(Part.measured)
        return parts
    }

    public var repositories: [Census.Repository.ID] {
        var named = results.map(\.repository) + lint.map(\.repository) + rules.map(\.repository) + sites.map(\.repository)
        named += gates.map(\.repository) + counts.map(\.repository) + uncounted.map(\.repository) + hops.map(\.repository)
        named += hidden.map(\.repository) + entries.map(\.repository) + measures.map(\.repository)
        named += growth.map(\.repository) + unsized.map(\.repository) + measured.map(\.repository)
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
            whole: whole,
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
            unsized: unsized.filter { keeps($0.repository, $0.head) },
            measured: measured.filter { keeps($0.repository, $0.head) }
        )
    }

    static func repositories(_ named: [Census.Repository.ID]) -> [Census.Repository.ID] {
        var seen: Set<String> = []
        return named.filter { seen.insert($0.underlying.lowercased()).inserted }
    }
}
