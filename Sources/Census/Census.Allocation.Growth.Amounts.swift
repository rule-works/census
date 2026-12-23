public import Cardinal
public import JSON
import JSON_Macros
import JSON_Tagged

extension Census.Allocation.Growth {
    @Coded
    public struct Amounts: Hashable, Sendable {
        public let calls: Cardinal
        public let bytes: Cardinal

        public init(calls: Cardinal, bytes: Cardinal) {
            self.calls = calls
            self.bytes = bytes
        }
    }
}

extension Census.Allocation.Growth.Amounts: JSON.Coded {}
