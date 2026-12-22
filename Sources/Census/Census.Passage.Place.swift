public import Tagged

extension Census.Passage {
    public struct Place: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let passage: Census.Passage

        public init(repository: Census.Repository.ID, passage: Census.Passage) {
            self.repository = repository
            self.passage = passage
        }
    }
}
