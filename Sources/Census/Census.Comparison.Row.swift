public import Cardinal
public import Git
import Git_JSON
public import JSON
import JSON_Macros
import JSON_Tagged
import Product_Macro

extension Census.Comparison {
    @Coded
    @Memberwise
    public struct Row: Hashable, Sendable {
        public let metric: Census.Measure.Metric
        @Default(nil) public let platform: Census.Check.Kind?
        @Default("") public let suite: String
        @Default(nil) public let before: Cardinal?
        @Default(nil) public let after: Cardinal?
        @Default(nil) public let head: Git.Object.ID?
        @Default(nil) public let load: Census.Measure.Load?
        @Default(nil) public let factor: Census.Measure.Factor?
        @Default(nil) public let reached: Census.Measure.Factor?
    }
}

extension Census.Comparison.Row {
    public var unjudged: Self {
        .init(metric: metric, platform: platform, suite: suite, before: before, after: after, head: head)
    }
}

extension Census.Comparison.Row: JSON.Coded {}
