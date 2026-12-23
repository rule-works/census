public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census {
    @Coded
    @Memberwise
    public struct Comparison: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let baseline: Git.Object.ID
        @Default(nil) public let head: Git.Object.ID?
        @Default([]) public let builds: [Build]
        @Default([]) public let measures: [Row]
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
