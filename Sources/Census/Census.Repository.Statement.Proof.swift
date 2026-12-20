public import Cardinal
public import JSON

extension Census.Repository.Statement {
    public struct Proof: Hashable, Sendable {
        public let tests: Cardinal
        public let passing: Cardinal

        public init?(tests: Cardinal, passing: Cardinal) {
            guard passing <= tests else { return nil }
            self.tests = tests
            self.passing = passing
        }
    }
}

extension Census.Repository.Statement.Proof: JSON.Coded {
    public static var coder: Coder { Coder() }
}
