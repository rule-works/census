public import Git

extension Census.Growth {
    public struct Held: Hashable, Sendable {
        public let head: Git.Object.ID
        public let targets: [Target]

        public init(head: Git.Object.ID, targets: [Target]) {
            self.head = head
            self.targets = targets
        }
    }
}
