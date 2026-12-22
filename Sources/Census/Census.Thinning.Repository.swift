public import JSON
import JSON_Macros
import JSON_Tagged
public import Tagged

extension Census.Thinning {
    @Coded(nulls: .omitted)
    public struct Repository: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let `class`: Census.Repository.Class
        public let root: Census.Thinning.Size
        public let leaf: Census.Thinning.Size
        public let signal: String
        public var verdict: Census.Verdict?

        public init(
            repository: Census.Repository.ID,
            class stated: Census.Repository.Class,
            root: Census.Thinning.Size,
            leaf: Census.Thinning.Size,
            signal: String,
            verdict: Census.Verdict? = nil
        ) {
            self.repository = repository
            self.class = stated
            self.root = root
            self.leaf = leaf
            self.signal = signal
            self.verdict = verdict
        }
    }
}

extension Census.Thinning.Repository: JSON.Coded {}
