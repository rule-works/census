public import JSON
import JSON_Macros

extension Census.Comparison {
    @Coded
    public struct Build: Hashable, Sendable {
        public let platform: Census.Check.Kind
        public let before: Census.Result?
        public let after: Census.Result?

        public init(platform: Census.Check.Kind, before: Census.Result? = nil, after: Census.Result? = nil) {
            self.platform = platform
            self.before = before
            self.after = after
        }
    }
}

extension Census.Comparison.Build: JSON.Coded {}
