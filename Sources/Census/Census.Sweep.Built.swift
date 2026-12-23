import Product_Macro
public import Time

extension Census.Sweep {
    @Memberwise
    public struct Built: Hashable, Sendable {
        public let id: ID
        public let run: String
        public let started: Time.Instant?
        public let at: Time.Instant
        public let states: [State]
    }
}

extension Census.Sweep.Built {
    @Memberwise
    public struct State: Hashable, Sendable {
        public let repository: Census.Repository.ID
        public let head: String
        public let state: Census.Check.State
    }
}
