public import Cardinal
public import Git
import Product_Macro

extension Census.Testing {
    // UNFROZEN: A record of fields still being designed.
    @Memberwise
    public struct Body: Hashable, Sendable {
        public let name: String
        public let file: Git.Path
        public let line: Cardinal
        public let digest: String
    }
}
