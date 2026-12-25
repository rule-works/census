public import Cardinal
public import Git
import Product_Macro
public import Tagged

extension Census.Testing {
    // UNFROZEN: A record of fields still being designed.
    @Memberwise
    public struct Body: Hashable, Sendable {
        public let name: String
        public let file: Git.Path
        public let line: Cardinal
        public let digest: Census.Testing.Body.Digest
    }
}

extension Census.Testing.Body {
    public typealias Digest = Tagged<Census.Testing.Body, Swift.String>
}
