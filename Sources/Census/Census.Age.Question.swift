extension Census.Age {
    public struct Question: Hashable, Sendable {
        public let run: Census.Run.ID?
        public let repository: Census.Repository.ID?

        public init(run: Census.Run.ID? = nil, repository: Census.Repository.ID? = nil) {
            self.run = run
            self.repository = repository
        }
    }
}
