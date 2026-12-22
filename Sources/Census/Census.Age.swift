public import JSON
import JSON_Macros

extension Census {
    @Coded
    public struct Age: Hashable, Sendable {
        public let run: Census.Run?
        public let facts: [Fact]

        public init(run: Census.Run?, facts: [Fact] = []) {
            self.run = run
            self.facts = facts
        }
    }
}

extension Census.Age: JSON.Coded {}
