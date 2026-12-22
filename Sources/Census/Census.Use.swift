public import Tagged

extension Census {
    public struct Use: Hashable, Sendable {
        public let source: Census.Revision.ID
        public let target: Census.Revision.ID
        public let within: String
        public let traits: [String]
        public let tested: Bool
        public let product: String

        public init(source: Census.Revision.ID, target: Census.Revision.ID, within: String, traits: [String] = [], tested: Bool = false, product: String = "") {
            self.source = source
            self.target = target
            self.within = within
            self.traits = traits
            self.tested = tested
            self.product = product
        }
    }
}
