import Product_Macro
public import Tagged

extension Census {
    @Memberwise
    public struct Candidate: Hashable, Sendable {
        public let kind: Census.Revision.ID
        public let parent: Census.Revision.ID
    }
}
