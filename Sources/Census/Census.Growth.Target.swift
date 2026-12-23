public import Cardinal

extension Census.Growth {
    public struct Target: Hashable, Sendable {
        public let name: String
        public let lines: Cardinal

        public init(name: String, lines: Cardinal) {
            self.name = name
            self.lines = lines
        }
    }
}
