public import Cardinal
public import JSON
import JSON_Macros

extension Census.Coverage {
    @Coded
    public struct Lines: Hashable, Sendable {
        public let total: Cardinal
        public let executed: Cardinal

        public init(total: Cardinal, executed: Cardinal) {
            self.total = total
            self.executed = executed
        }
    }
}

extension Census.Coverage.Lines: JSON.Coded {}
