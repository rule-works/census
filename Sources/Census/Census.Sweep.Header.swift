import Product_Macro
public import Time

extension Census.Sweep {
    @Memberwise
    public struct Header: Hashable, Sendable {
        public let kind: Census.Check.Kind
        public let run: String
        @Default(nil) public let started: Time.Instant?
        public let at: Time.Instant
        @Default(false) public let partial: Bool
        @Default(false) public let whole: Bool
        @Default("") public let rule: String
        @Default("") public let swift: String
        @Default("") public let image: String
        @Default([]) public let jobs: [Census.Sweep.Job]
    }
}
