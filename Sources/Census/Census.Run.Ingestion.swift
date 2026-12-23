public import Cardinal
import Product_Macro
public import Tagged

extension Census.Run {
    @Memberwise
    public struct Ingestion: Hashable, Sendable {
        public let run: Census.Run.ID
        public let stored: Cardinal
        public let known: Cardinal
    }
}
