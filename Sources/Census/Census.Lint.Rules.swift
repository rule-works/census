public import JSON
import JSON_Macros

extension Census.Lint {
    @Coded
    public struct Rules: Hashable, Sendable {
        public let totals: [Census.Lint.Total]
        public let counts: [Census.Lint.Count]

        public init(totals: [Census.Lint.Total], counts: [Census.Lint.Count]) {
            self.totals = totals
            self.counts = counts
        }
    }
}

extension Census.Lint.Rules: JSON.Coded {}
