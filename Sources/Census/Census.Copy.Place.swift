public import Tagged

extension Census.Copy {
    public struct Place: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let copy: Census.Copy

        public init(repository: Census.Repository.ID, copy: Census.Copy) {
            self.repository = repository
            self.copy = copy
        }
    }
}
