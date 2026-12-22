public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged

extension Census {
    @Coded
    public struct Comparison: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let baseline: Git.Object.ID
        public let head: Git.Object.ID?
        public let builds: [Build]
        public let measures: [Row]

        public init(
            repository: Census.Repository.ID,
            baseline: Git.Object.ID,
            head: Git.Object.ID? = nil,
            builds: [Build] = [],
            measures: [Row] = []
        ) {
            self.repository = repository
            self.baseline = baseline
            self.head = head
            self.builds = builds
            self.measures = measures
        }
    }
}

extension Census.Comparison {
    public init(
        repository: Census.Repository.ID,
        baseline: Git.Object.ID,
        head: Git.Object.ID?,
        before: [Census.Result],
        after: [Census.Result],
        measures: [Row]
    ) {
        self.init(
            repository: repository,
            baseline: baseline,
            head: head,
            builds: Census.Check.Kind.allCases.compactMap { platform in
                let first = before.first { $0.kind == platform }
                let last = after.first { $0.kind == platform }
                guard first != nil || last != nil else { return nil }
                return Build(platform: platform, before: first, after: last)
            },
            measures: Census.Measure.Metric.allCases.flatMap { metric in measures.filter { $0.metric == metric } }
        )
    }
}

extension Census.Comparison: JSON.Coded {}
