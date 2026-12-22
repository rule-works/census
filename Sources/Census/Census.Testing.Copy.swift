public import JSON
import JSON_Macros

extension Census.Testing {
    @Coded
    public struct Copy: Hashable, Sendable {
        public let test: Place
        public let below: [Place]

        public init(test: Place, below: [Place]) {
            self.test = test
            self.below = below
        }
    }
}

extension Census.Testing.Copy: JSON.Coded {}
