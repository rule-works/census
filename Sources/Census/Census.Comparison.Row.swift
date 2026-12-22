public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged

extension Census.Comparison {
    @Coded
    public struct Row: Hashable, Sendable {
        public let metric: Census.Measure.Metric
        public let platform: Census.Check.Kind?
        public let suite: String
        public let before: Cardinal?
        public let after: Cardinal?
        public let head: Git.Object.ID?

        public init(
            metric: Census.Measure.Metric,
            platform: Census.Check.Kind? = nil,
            suite: String = "",
            before: Cardinal? = nil,
            after: Cardinal? = nil,
            head: Git.Object.ID? = nil
        ) {
            self.metric = metric
            self.platform = platform
            self.suite = suite
            self.before = before
            self.after = after
            self.head = head
        }
    }
}

extension Census.Comparison.Row: JSON.Coded {}
